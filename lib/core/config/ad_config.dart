import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// AdMob configuration. The real app and unit ids are added by the owner after
/// the AdMob app exists; until then release builds run with ads off, and debug
/// builds use Google's public test units.
class AdConfig {
  // Real ids go here (also in AndroidManifest.xml and Info.plist).
  static const String _bannerAndroid =
      'ca-app-pub-1953373847953177/5278249850';
  static const String _interstitialAndroid =
      'ca-app-pub-1953373847953177/8970082857';
  static const String _bannerIos =
      'ca-app-pub-1953373847953177/2404674502';
  static const String _interstitialIos =
      'ca-app-pub-1953373847953177/9968624708';

  // Google public test units.
  static const String _testBannerAndroid =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitialAndroid =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testBannerIos = 'ca-app-pub-3940256099942544/2934735716';
  static const String _testInterstitialIos =
      'ca-app-pub-3940256099942544/4411468910';

  static bool get _android => Platform.isAndroid;

  /// Ads run in debug with test units, and in release only once real ids exist.
  static bool get enabled => !kReleaseMode || bannerUnitId.isNotEmpty;

  static String get bannerUnitId => kReleaseMode
      ? (_android ? _bannerAndroid : _bannerIos)
      : (_android ? _testBannerAndroid : _testBannerIos);

  static String get interstitialUnitId => kReleaseMode
      ? (_android ? _interstitialAndroid : _interstitialIos)
      : (_android ? _testInterstitialAndroid : _testInterstitialIos);

  static const bool tagForChildDirectedTreatment = false;
  static const String maxAdContentRating = 'G';
}
