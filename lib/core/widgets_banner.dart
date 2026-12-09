import 'package:material_ui/material_ui.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'config/ad_config.dart';
import 'services/ad_service.dart';
import 'services/purchase_service.dart';

/// Adaptive banner. Takes no space until an ad has loaded, and nothing for
/// premium users or when consent does not allow ad requests.
class BannerAdBox extends StatefulWidget {
  const BannerAdBox({super.key});

  @override
  State<BannerAdBox> createState() => _BannerAdBoxState();
}

class _BannerAdBoxState extends State<BannerAdBox> {
  BannerAd? _ad;
  bool _loaded = false;
  int _retry = 2;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    AdService.ready.addListener(_start);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
    AdService.init();
  }

  Future<void> _start() async {
    if (_disposed || _ad != null || !AdService.canRequestAds) return;
    if (await AdService.isPremium() || !mounted) return;
    final width = MediaQuery.of(context).size.width.truncate();
    final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    if (size == null || _disposed) return;
    final ad = BannerAd(
      adUnitId: AdConfig.bannerUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          _retry = 2;
          if (!_disposed) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (a, e) {
          a.dispose();
          _ad = null;
          if (!_disposed) setState(() => _loaded = false);
          Future.delayed(Duration(seconds: _retry), _start);
          _retry = (_retry * 2).clamp(2, 64);
        },
      ),
    );
    _ad = ad;
    ad.load();
  }

  @override
  void dispose() {
    _disposed = true;
    AdService.ready.removeListener(_start);
    _ad?.dispose();
    super.dispose();
  }

  /// Height held for the banner before it loads, so the page above it does not
  /// jump when the ad arrives. Pro users get nothing at all.
  static const double _reservedHeight = 56;

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    return ValueListenableBuilder<ProState>(
      valueListenable: PurchaseService.state,
      builder: (context, s, _) {
        if (s.noAds) return const SizedBox.shrink();
        // No unit id in this build (release is ads-free by design): take no
        // space at all rather than leaving a blank strip.
        if (!AdConfig.enabled) return const SizedBox.shrink();
        if (!_loaded || ad == null) {
          return const SizedBox(height: _reservedHeight);
        }
        return _banner(ad);
      },
    );
  }

  Widget _banner(BannerAd ad) {
    return SafeArea(
      top: false,
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }
}
