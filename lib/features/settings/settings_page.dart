import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/services/ad_service.dart';
import '../../core/services/purchase_service.dart';
import '../paywall/paywall_page.dart';
import '../../core/l10n/strings.dart';
import '../../core/pickers.dart';
import '../../core/reminder_sync.dart';
import '../../core/reminders.dart';
import '../../core/store/app_store.dart';
import '../../core/zakat/zakat_engine.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _open(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final app = ref.watch(appProvider);
    final store = ref.read(appProvider.notifier);

    Widget header(String text) => Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(4, 20, 4, 8),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w800,
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(context.t('settingsTitle'))),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 24),
        children: [
          header(context.t('language')),
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: LanguagePicker(),
          ),
          header(context.t('currency')),
          const CurrencyPicker(),
          header(context.t('schoolTitle')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.t('schoolSub')),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final k in const [
                        'Hanafi',
                        'Shafii',
                        'Maliki',
                        'Hanbali',
                      ])
                        ChoiceChip(
                          label: Text(context.t('school$k')),
                          selected: k == 'Hanafi'
                              ? app.input.countPersonalJewelry
                              : !app.input.countPersonalJewelry,
                          onSelected: (_) => store.updateInput(
                            (i) =>
                                i.copyWith(countPersonalJewelry: k == 'Hanafi'),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.t(
                      app.input.countPersonalJewelry
                          ? 'schoolHanafiSub'
                          : 'schoolOtherSub',
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          header(context.t('remTitle')),
          Card(
            child: SwitchListTile(
              title: Text(context.t('remSwitch')),
              subtitle: Text(context.t('remSwitchSub')),
              value: app.reminders,
              onChanged: (v) async {
                final msg = ScaffoldMessenger.of(context);
                final noDate = context.t('remNeedDate');
                final denied = context.t('remDenied');
                if (!v) {
                  store.setReminders(false);
                  await ZakatReminders.cancel();
                  return;
                }
                if (!PurchaseService.proUnlocked) {
                  await openPaywall(context);
                  return;
                }
                if (app.hawlStart == null) {
                  msg
                    ..clearSnackBars()
                    ..showSnackBar(SnackBar(content: Text(noDate)));
                  return;
                }
                final ok = await ZakatReminders.requestPermission();
                if (!ok) {
                  msg
                    ..clearSnackBars()
                    ..showSnackBar(SnackBar(content: Text(denied)));
                  return;
                }
                store.setReminders(true);
                if (context.mounted) {
                  await syncReminders(context, ref.read(appProvider));
                }
              },
            ),
          ),
          header(context.t('calcOptions')),
          Card(
            child: Column(
              children: [
                RadioGroup<NisabBasis>(
                  groupValue: app.input.basis,
                  onChanged: (v) =>
                      store.updateInput((i) => i.copyWith(basis: v)),
                  child: Column(
                    children: [
                      RadioListTile<NisabBasis>(
                        title: Text(context.t('basisSilver')),
                        subtitle: Text(context.t('basisSilverSub')),
                        value: NisabBasis.silver,
                      ),
                      RadioListTile<NisabBasis>(
                        title: Text(context.t('basisGold')),
                        subtitle: Text(context.t('basisGoldSub')),
                        value: NisabBasis.gold,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                SwitchListTile(
                  title: Text(context.t('countJewelry')),
                  subtitle: Text(context.t('countJewelrySub')),
                  value: app.input.countPersonalJewelry,
                  onChanged: (v) => store.updateInput(
                    (i) => i.copyWith(countPersonalJewelry: v),
                  ),
                ),
              ],
            ),
          ),
          header(context.t('theme')),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: 'system',
                label: Text(context.t('themeSystem')),
              ),
              ButtonSegment(
                value: 'light',
                label: Text(context.t('themeLight')),
              ),
              ButtonSegment(value: 'dark', label: Text(context.t('themeDark'))),
            ],
            selected: {app.themeCode},
            onSelectionChanged: (s) => store.setTheme(s.first),
          ),
          if (context.lang == 'ur')
            SwitchListTile(
              title: Text(context.t('nastaliq')),
              value: app.nastaliq,
              onChanged: store.setNastaliq,
            ),
          header(context.t('textSize')),
          Slider(
            min: 0.9,
            max: 1.3,
            divisions: 4,
            value: app.textScale,
            onChanged: store.setTextScale,
          ),
          header(context.t('about')),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.star_outline),
                  title: Text(context.t('rateApp')),
                  onTap: () async {
                    final r = InAppReview.instance;
                    if (await r.isAvailable()) {
                      await r.requestReview();
                    } else {
                      await _open(AppConfig.playStoreUrl);
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.share_outlined),
                  title: Text(context.t('shareApp')),
                  onTap: () => SharePlus.instance.share(
                    ShareParams(
                      text: context.t('shareAppText', {
                        'url': AppConfig.playStoreUrl,
                      }),
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.apps),
                  title: Text(context.t('moreApps')),
                  onTap: () => _open(AppConfig.ourAppsUrl),
                ),
                if (PurchaseService.available) ...[
                  ValueListenableBuilder<ProState>(
                    valueListenable: PurchaseService.state,
                    builder: (context, s, _) => ListTile(
                      leading: const Icon(Icons.workspace_premium_outlined),
                      title: Text(
                        s.pro ? context.t('proActive') : context.t('proTile'),
                      ),
                      onTap: s.pro ? null : () => openPaywall(context),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.restore),
                    title: Text(context.t('restore')),
                    onTap: () async {
                      final msg = ScaffoldMessenger.of(context);
                      final ok = context.t('restoreDone');
                      final none = context.t('restoreNone');
                      final un = context.t('storeUnavailable');
                      final r = await PurchaseService.restore();
                      msg
                        ..clearSnackBars()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(r == null ? un : (r ? ok : none)),
                          ),
                        );
                    },
                  ),
                ],
                FutureBuilder<bool>(
                  future: AdService.privacyOptionsRequired(),
                  builder: (context, snap) => snap.data == true
                      ? ListTile(
                          leading: const Icon(Icons.tune),
                          title: Text(context.t('adPrivacy')),
                          onTap: AdService.showPrivacyOptions,
                        )
                      : const SizedBox.shrink(),
                ),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: Text(context.t('privacy')),
                  onTap: () => _open(AppConfig.privacyPolicyUrl),
                ),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: Text(context.t('terms')),
                  onTap: () => _open(AppConfig.termsOfUseUrl),
                ),
                ListTile(
                  leading: const Icon(Icons.mail_outline),
                  title: Text(context.t('support')),
                  subtitle: const Text(AppConfig.supportEmail),
                  onTap: () => _open('mailto:${AppConfig.supportEmail}'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: FutureBuilder<PackageInfo>(
              future: PackageInfo.fromPlatform(),
              builder: (context, snap) => Text(
                context.t('version', {'v': snap.data?.version ?? ''}),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
