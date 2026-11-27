import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/purchase_service.dart';
import '../../core/theme/app_theme.dart';

/// One-time "Pro" purchase screen. Prices come from RevenueCat; nothing is
/// shown as buyable until an offering with a package exists.
class PaywallPage extends StatefulWidget {
  const PaywallPage({super.key});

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

  Future<void> _load() async {
    final o = await PurchaseService.offerings();
    final pk = o?.current?.availablePackages ?? const <Package>[];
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
    return Scaffold(
      appBar: AppBar(),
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
            const SizedBox(height: 20),
            for (final k in ['proB1', 'proB3', 'proB4'])
              ListTile(
                leading: const Icon(Icons.check_circle, color: AppColors.seed),
                title: Text(context.t(k)),
              ),
            const SizedBox(height: 16),
            if (pro)
              Center(child: Text(context.t('proActive')))
            else if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_package == null)
              Text(
                context.t('storeUnavailable'),
                textAlign: TextAlign.center,
              )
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
                    trailing: Text(
                      p.storeProduct.priceString,
                      style: theme.textTheme.titleMedium,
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
    );
  }
}
