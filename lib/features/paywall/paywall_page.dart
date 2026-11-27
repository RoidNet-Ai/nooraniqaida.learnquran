import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/config/iap_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/purchase_service.dart';
import '../../core/theme/app_theme.dart';

/// Opens the paywall. After the first close without a purchase, a one-time
/// welcome offering (if one exists in RevenueCat) is shown once.
Future<void> openPaywall(BuildContext context, {bool welcome = false}) async {
  await context.push('/paywall', extra: welcome);
  if (welcome || PurchaseService.state.value.noAds) return;
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool('welcome_offer_seen') ?? false) return;
  final offers = await PurchaseService.offerings();
  if (offers?.all[IAPConfig.welcomeOfferingId] == null) return;
  await prefs.setBool('welcome_offer_seen', true);
  if (context.mounted) await context.push('/paywall', extra: true);
}

class PaywallPage extends StatefulWidget {
  const PaywallPage({super.key, this.welcome = false});
  final bool welcome;

  @override
  State<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends State<PaywallPage> {
  Offering? _offering;
  bool _loading = true;
  bool _busy = false;
  String? _selected;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final o = await PurchaseService.offerings();
    final off = widget.welcome
        ? (o?.all[IAPConfig.welcomeOfferingId] ?? o?.current)
        : o?.current;
    if (!mounted) return;
    final pk = _buyable(off);
    setState(() {
      _offering = off;
      _loading = false;
      _selected = pk.isEmpty ? null : _pick(pk).identifier;
    });
  }

  static bool _isTip(Package p) => p.storeProduct.identifier.contains('tip');
  static bool _isPro(Package p) => p.storeProduct.identifier.contains('pro');

  List<Package> _buyable(Offering? o) =>
      (o?.availablePackages ?? const <Package>[])
          .where((p) => !_isTip(p))
          .toList();

  Package _pick(List<Package> l) => l.firstWhere(_isPro, orElse: () => l.first);

  void _msg(String s) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(s)));

  Future<void> _buy(Package p) async {
    setState(() => _busy = true);
    final r = await PurchaseService.buy(p);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (r) {
      case PurchaseOutcome.success:
        _msg(context.t('purchaseDone'));
        context.pop();
      case PurchaseOutcome.cancelled:
        break;
      case PurchaseOutcome.unavailable:
        _msg(context.t('storeUnavailable'));
      case PurchaseOutcome.failed:
        _msg(context.t('purchaseFailed'));
    }
  }

  Future<void> _restore() async {
    setState(() => _busy = true);
    final r = await PurchaseService.restore();
    if (!mounted) return;
    setState(() => _busy = false);
    if (r == null) {
      _msg(context.t('storeUnavailable'));
    } else if (r) {
      _msg(context.t('restoreDone'));
      context.pop();
    } else {
      _msg(context.t('restoreNone'));
    }
  }

  String _name(Package p) =>
      _isPro(p) ? context.t('proTitle') : context.t('adsOnlyTitle');
  String _sub(Package p) =>
      _isPro(p) ? context.t('proSub') : context.t('adsOnlySub');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pk = _buyable(_offering);
    Package? sel;
    for (final p in pk) {
      if (p.identifier == _selected) sel = p;
    }

    Widget benefit(IconData i, String key) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(i, color: scheme.primary, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(context.t(key), style: theme.textTheme.bodyLarge),
          ),
        ],
      ),
    );

    Widget card(Package p) {
      final on = p.identifier == _selected;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: on ? scheme.primaryContainer : scheme.surfaceContainerHigh,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: on ? scheme.primary : scheme.outlineVariant,
              width: on ? 2 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _selected = p.identifier),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(
                    on ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _name(p),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(_sub(p), style: theme.textTheme.bodySmall),
                        Text(
                          context.t('oneTime'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    p.storeProduct.priceString,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: IconButton(
                tooltip: context.t('later'),
                icon: const Icon(Icons.close),
                onPressed: () => context.pop(),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                children: [
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: AppColors.seed,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.nightlight_round,
                        color: Color(0xFFFFE9A8),
                        size: 40,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    widget.welcome
                        ? context.t('welcomeOfferTitle')
                        : context.t('proTitle'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.t('proSub'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  benefit(Icons.history, 'proB1'),
                  benefit(Icons.notifications_active_outlined, 'proB2'),
                  benefit(Icons.picture_as_pdf_outlined, 'proB3'),
                  benefit(Icons.block, 'proB4'),
                  const SizedBox(height: 18),
                  if (_loading)
                    const Center(child: CircularProgressIndicator())
                  else if (pk.isEmpty)
                    Column(
                      children: [
                        Text(
                          context.t('storeUnavailable'),
                          textAlign: TextAlign.center,
                        ),
                        TextButton(
                          onPressed: _load,
                          child: const Icon(Icons.refresh),
                        ),
                      ],
                    )
                  else
                    for (final p in pk) card(p),
                  if (sel != null) ...[
                    const SizedBox(height: 4),
                    FilledButton(
                      onPressed: _busy ? null : () => _buy(sel!),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: _busy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                context.t('buy', {
                                  'price': sel.storeProduct.priceString,
                                }),
                              ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    context.t('termsNote'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      TextButton(
                        onPressed: _busy ? null : _restore,
                        child: Text(context.t('restore')),
                      ),
                      TextButton(
                        onPressed: () =>
                            launchUrl(Uri.parse(AppConfig.privacyPolicyUrl)),
                        child: Text(context.t('privacy')),
                      ),
                      TextButton(
                        onPressed: () =>
                            launchUrl(Uri.parse(AppConfig.termsOfUseUrl)),
                        child: Text(context.t('terms')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Soft offer after a completed calculation: on the 2nd save, then every 5th.
/// Returns true when it was shown (the caller then skips its interstitial).
Future<bool> maybeSoftOffer(BuildContext context) async {
  if (!PurchaseService.available || PurchaseService.state.value.noAds) {
    return false;
  }
  final prefs = await SharedPreferences.getInstance();
  final n = (prefs.getInt('save_count') ?? 0) + 1;
  await prefs.setInt('save_count', n);
  if (n != 2 && (n < 7 || (n - 2) % 5 != 0)) return false;
  if (!context.mounted) return false;
  final go = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              c.t('softTitle'),
              style: Theme.of(c).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(c.t('softBody')),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(c.t('later')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(c.t('seeOptions')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (go == true && context.mounted) await openPaywall(context);
  return true;
}

/// Optional consumable tip. Looks for a package whose product id has "tip".
Future<void> leaveTip(BuildContext context) async {
  final msg = ScaffoldMessenger.of(context);
  final unavailable = context.t('storeUnavailable');
  final thanks = context.t('tipThanks');
  final failed = context.t('purchaseFailed');
  final o = await PurchaseService.offerings();
  Package? tip;
  for (final off in o?.all.values ?? const <Offering>[]) {
    for (final p in off.availablePackages) {
      if (p.storeProduct.identifier.contains('tip')) tip = p;
    }
  }
  if (tip == null) {
    msg
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(unavailable)));
    return;
  }
  final r = await PurchaseService.buy(tip);
  if (r == PurchaseOutcome.cancelled) return;
  msg
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(content: Text(r == PurchaseOutcome.success ? thanks : failed)),
    );
}
