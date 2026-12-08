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

/// One-time "Pro" purchase screen. Prices come from RevenueCat; nothing is
/// shown as buyable until an offering with a package exists.
class PaywallPage extends StatefulWidget {
  const PaywallPage({super.key, this.welcome = false});

  /// True when showing the one-time welcome offer (offerings['welcome']).
  final bool welcome;

  @override
  State<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends State<PaywallPage> {
  List<Package> _packages = const [];
  Package? _package;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Offerings? _offerings;

  Future<void> _load() async {
    final o = await PurchaseService.offerings();
    _offerings = o;
    final pk = (widget.welcome ? o?.all['welcome'] : o?.current)
            ?.availablePackages ??
        const <Package>[];
    if (!mounted) return;
    // Order: yearly, monthly, lifetime. Yearly is preselected.
    int rank(Package p) => switch (p.packageType) {
      PackageType.annual => 0,
      PackageType.monthly => 1,
      PackageType.lifetime => 2,
      _ => 3,
    };
    final sorted = [...pk]..sort((a, b) => rank(a).compareTo(rank(b)));
    setState(() {
      _packages = sorted;
      _package = sorted.isEmpty ? null : sorted.first;
      _loading = false;
    });
  }

  /// Full price of the matching regular package, only when the welcome
  /// price is really lower. Both numbers come from the store.
  String? _compareAt(Package p) {
    if (!widget.welcome) return null;
    final current = _offerings?.current;
    if (current == null) return null;
    for (final r in current.availablePackages) {
      if (r.packageType == p.packageType &&
          r.storeProduct.price > p.storeProduct.price) {
        return r.storeProduct.priceString;
      }
    }
    return null;
  }

  /// Closing opens the one-time welcome offer once, only when the store
  /// actually has a welcome offering with packages.
  Future<void> _close() async {
    if (!widget.welcome && !PurchaseService.state.value.pro) {
      final prefs = await SharedPreferences.getInstance();
      final already = prefs.getBool('pw_welcome_shown') ?? false;
      if (!already) {
        final w = _offerings?.all['welcome'];
        if (w != null && w.availablePackages.isNotEmpty) {
          await prefs.setBool('pw_welcome_shown', true);
          if (!mounted) return;
          context.pushReplacement('/paywall', extra: 'welcome');
          return;
        }
      }
    }
    if (mounted) context.pop();
  }

  void _msg(String s) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(s)));

  Future<void> _buy() async {
    final p = _package;
    if (p == null) return;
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

  static String _planKey(Package p) => switch (p.packageType) {
    PackageType.annual => 'planYearly',
    PackageType.monthly => 'planMonthly',
    _ => 'planLifetime',
  };

  Future<void> _open(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pro = PurchaseService.state.value.pro;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: context.t('close'),
          icon: const Icon(Icons.close),
          onPressed: _close,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Icon(Icons.workspace_premium, size: 72, color: AppColors.gold),
            const SizedBox(height: 12),
            Text(
              context.t('proTitle'),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            Text(
              context.t('proSub'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            if (widget.welcome)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Chip(
                  avatar: const Icon(Icons.local_offer_rounded, size: 18),
                  label: Text(context.t('pwWelcomeChip')),
                ),
              ),
            const SizedBox(height: 20),
            const _CompareTable(),
            const SizedBox(height: 16),
            if (pro)
              Center(child: Text(context.t('proActive')))
            else if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_package == null)
              Text(context.t('storeUnavailable'), textAlign: TextAlign.center)
            else ...[
              for (final p in _packages)
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: p == _package
                          ? AppColors.seed
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: ListTile(
                    onTap: () => setState(() => _package = p),
                    leading: Icon(
                      p == _package
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: AppColors.seed,
                    ),
                    title: Text(context.t(_planKey(p))),
                    subtitle: Text(context.t('${_planKey(p)}Note')),
                    trailing: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (_compareAt(p) != null)
                          Text(
                            _compareAt(p)!,
                            style: theme.textTheme.labelSmall?.copyWith(
                                decoration: TextDecoration.lineThrough),
                          ),
                        Text(
                          p.storeProduct.priceString,
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              SizedBox(
                height: 54,
                child: FilledButton(
                  onPressed: _busy ? null : _buy,
                  child: Text(context.t('subscribe')),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              context.t('renewTerms'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            TextButton(
              onPressed: _busy ? null : _restore,
              child: Text(context.t('restore')),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                TextButton(
                  onPressed: () => _open(AppConfig.privacyPolicyUrl),
                  child: Text(context.t('privacyPolicy')),
                ),
                TextButton(
                  onPressed: () => _open(AppConfig.termsOfUseUrl),
                  child: Text(context.t('termsOfUse')),
                ),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }
}


/// Free vs Pro, so the user sees exactly what the paid plan changes.
class _CompareTable extends StatelessWidget {
  const _CompareTable();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final small =
        theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w800);
    final rows = <(IconData, String, String, String)>[
      (
        Icons.menu_book_rounded,
        context.t('pwRowLessons'),
        context.t('pwLFree', {'n': '${IAPConfig.freeLessons}'}),
        context.t('pwLPro')
      ),
      (
        Icons.block_rounded,
        context.t('pwRowAds'),
        context.t('pwAFree'),
        context.t('pwAPro')
      ),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
        child: Column(
          children: [
            Row(children: [
              const Expanded(flex: 5, child: SizedBox()),
              Expanded(
                  flex: 3,
                  child: Center(
                      child: Text(context.t('pwColFree'), style: small))),
              Expanded(
                flex: 3,
                child: Center(
                  child: Text(context.t('pwColPro'),
                      style: small?.copyWith(color: scheme.primary)),
                ),
              ),
            ]),
            const Divider(height: 16),
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(children: [
                  Expanded(
                    flex: 5,
                    child: Row(children: [
                      Icon(r.$1, size: 18, color: scheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(r.$2,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ]),
                  ),
                  Expanded(
                    flex: 3,
                    child: Center(
                      child: Text(r.$3,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Center(
                      child: Text(r.$4,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: scheme.primary)),
                    ),
                  ),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}
