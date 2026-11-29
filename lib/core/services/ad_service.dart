import 'dart:async';
import 'dart:io' show Platform;

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/ad_config.dart';
import '../config/iap_config.dart';
import 'purchase_service.dart';

/// AdMob with UMP consent. Ads start only after the consent flow finishes.
/// Formats: adaptive banner and interstitial. Pro status is checked before an ad is shown.
class AdService {
  AdService._();

  static bool _initialized = false;
  static bool _canRequest = false;
  static Future<void>? _initFuture;
  static InterstitialAd? _interstitial;
  static bool _loading = false;
  static int _retry = 2;
  static DateTime? _lastShown;
  static final ValueNotifier<bool> ready = ValueNotifier(false);

  /// Set by widget and screenshot tests: no plugin calls, no ads.
  static bool disabled = false;

  static bool get canRequestAds =>
      !disabled && AdConfig.enabled && _initialized && _canRequest;

  static Future<bool> isPremium() async {
    if (PurchaseService.state.value.noAds) return true;
    final p = await SharedPreferences.getInstance();
    return p.getBool(IAPConfig.premiumStatusKey) ?? false;
  }

  static Future<void> init() {
    if (disabled || !AdConfig.enabled) return Future.value();
    return _initFuture ??= _doInit();
  }

  /// iOS: ask for tracking permission once the app is active, before ads start.
  static Future<void> _askTracking() async {
    if (!Platform.isIOS) return;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      if (await AppTrackingTransparency.trackingAuthorizationStatus ==
          TrackingStatus.notDetermined) {
        await AppTrackingTransparency.requestTrackingAuthorization();
      }
    } catch (e) {
      debugPrint('ATT: $e');
    }
  }

  static Future<void> _doInit() async {
    try {
      await _askTracking();
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          ageRestrictedTreatment: AdConfig.tagForChildDirectedTreatment
              ? AgeRestrictedTreatment.child
              : AgeRestrictedTreatment.unspecified,
          maxAdContentRating: MaxAdContentRating.g,
        ),
      );
      final done = Completer<void>();
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () async {
          await ConsentForm.loadAndShowConsentFormIfRequired((_) {
            if (!done.isCompleted) done.complete();
          });
        },
        (error) {
          debugPrint('UMP: ${error.message}');
          if (!done.isCompleted) done.complete();
        },
      );
      await done.future.timeout(const Duration(seconds: 20), onTimeout: () {});
      _canRequest = await ConsentInformation.instance.canRequestAds();
      if (_canRequest) {
        await MobileAds.instance.initialize();
        _initialized = true;
        ready.value = true;
        if (!await isPremium()) _loadInterstitial();
      }
    } catch (e) {
      debugPrint('AdService init: $e');
    }
  }

  /// Settings link so users can change their privacy choices.
  static Future<bool> privacyOptionsRequired() async {
    if (disabled) return false;
    if (!AdConfig.enabled) return false;
    return await ConsentInformation.instance
            .getPrivacyOptionsRequirementStatus() ==
        PrivacyOptionsRequirementStatus.required;
  }

  static void showPrivacyOptions() {
    ConsentForm.showPrivacyOptionsForm((e) {
      if (e != null) debugPrint('UMP options: ${e.message}');
    });
  }

  static void _loadInterstitial() {
    if (!canRequestAds || _loading || _interstitial != null) return;
    _loading = true;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitial = ad;
          _loading = false;
          _retry = 2;
        },
        onAdFailedToLoad: (e) {
          _loading = false;
          Future.delayed(Duration(seconds: _retry), _loadInterstitial);
          _retry = (_retry * 2).clamp(2, 64);
        },
      ),
    );
  }

  /// Shows an interstitial at a natural break, at most once every 3 minutes.
  static Future<void> maybeShowInterstitial() async {
    if (!canRequestAds || await isPremium()) return;
    final ad = _interstitial;
    final last = _lastShown;
    if (ad == null) {
      _loadInterstitial();
      return;
    }
    if (last != null &&
        DateTime.now().difference(last) < const Duration(minutes: 3)) {
      return;
    }
    _interstitial = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (a, e) {
        a.dispose();
        _loadInterstitial();
      },
    );
    _lastShown = DateTime.now();
    await ad.show();
  }
}
