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
    setState(() {
      _package = pk.isEmpty ? null : pk.first;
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
            for (final k in ['proB1', 'proB2', 'proB3', 'proB4'])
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
            else
              SizedBox(
                height: 54,
                child: FilledButton(
                  onPressed: _busy ? null : _buy,
                  child: Text(
                    context.t('buy', {
                      'price': _package!.storeProduct.priceString,
                    }),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Text(
              context.t('termsNote'),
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
