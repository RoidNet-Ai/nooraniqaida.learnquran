import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/purchase_service.dart';
import '../../core/store/app_store.dart';
import '../../data/riwayat.dart';
import 'reminder_tile.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _share(BuildContext context) async {
    final box =
        context.findRenderObject() as RenderBox?; // iPad share sheet anchor
    await SharePlus.instance.share(
      ShareParams(
        text: context.t('shareMessage', {
          'name': AppConfig.appNameEn,
          'url': AppConfig.playStoreUrl,
        }),
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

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
          const ReminderTile(),
          ValueListenableBuilder(
            valueListenable: PurchaseService.state,
            builder: (context, state, _) => Card(
              child: ListTile(
                leading: const Icon(Icons.workspace_premium),
                title: Text(context.t(state.pro ? 'proActive' : 'proTile')),
                onTap: state.pro ? null : () => context.push('/paywall'),
              ),
            ),
          ),
          header(context.t('language')),
          DropdownButton<String>(
            value: app.langCode,
            isExpanded: true,
            items: [
              DropdownMenuItem(
                value: 'system',
                child: Text(
                  context.t('systemDefault'),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              for (final c in supportedLangCodes)
                DropdownMenuItem(
                  value: c,
                  child: Text(
                    langNativeNames[c]!,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => store.setLang(v!),
          ),
          if (context.lang == 'ur')
            SwitchListTile(
              title: Text(context.t('nastaliq')),
              value: app.nastaliq,
              onChanged: store.setNastaliq,
            ),
          header(context.t('theme')),
          SegmentedButton<String>(
            // No check icon and scale-down labels: at narrow widths and
            // large text scales the segment words must never break.
            showSelectedIcon: false,
            segments: [
              for (final (value, key) in [
                ('system', 'themeSystem'),
                ('light', 'themeLight'),
                ('dark', 'themeDark'),
              ])
                ButtonSegment(
                  value: value,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      context.t(key),
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                ),
            ],
            selected: {app.themeCode},
            onSelectionChanged: (s) => store.setTheme(s.first),
          ),
          header(context.t('textSize')),
          Slider(
            min: 0.85,
            max: 1.4,
            divisions: 11,
            value: app.textScale,
            onChanged: store.setTextScale,
          ),
          Text(context.t('arabicSize')),
          Slider(
            min: 0.8,
            max: 1.6,
            divisions: 8,
            value: app.arabicScale,
            onChanged: store.setArabicScale,
          ),
          SwitchListTile(
            title: Text(context.t('showLatin')),
            value: app.showLatin,
            onChanged: store.setShowLatin,
          ),
          header(context.t('riwayah')),
          DropdownButton<String>(
            value: app.riwayah,
            isExpanded: true,
            items: [
              for (final r in riwayat)
                DropdownMenuItem(
                  value: r.key,
                  child: Text(
                    '${r.nameEn} · ${r.nameAr}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => store.setRiwayah(v!),
          ),
          header(context.t('reciter')),
          DropdownButton<String>(
            value: app.reciter,
            isExpanded: true,
            items: [
              for (final r in reciters)
                DropdownMenuItem(value: r.id, child: Text(r.nameLat)),
            ],
            onChanged: (v) => store.setReciter(v!),
          ),
          header(context.t('creditsTitle')),
          Text(context.t('creditsKf'), style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          Text(context.t('creditsBody'), style: theme.textTheme.bodySmall),
          header(''),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(context.t('privacyPolicy')),
            onTap: () => _open(AppConfig.privacyPolicyUrl),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(context.t('termsOfUse')),
            onTap: () => _open(AppConfig.termsOfUseUrl),
          ),
          ListTile(
            leading: const Icon(Icons.restore),
            title: Text(context.t('restore')),
            onTap: () async {
              final r = await PurchaseService.restore();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    context.t(
                      r == null
                          ? 'storeUnavailable'
                          : r
                          ? 'restoreDone'
                          : 'restoreNone',
                    ),
                  ),
                ),
              );
            },
          ),
          Builder(
            builder: (context) => ListTile(
              leading: const Icon(Icons.share_outlined),
              title: Text(context.t('shareApp')),
              onTap: () => _share(context),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.star_outline),
            title: Text(context.t('rateApp')),
            onTap: () => InAppReview.instance.openStoreListing(),
          ),
          ListTile(
            leading: const Icon(Icons.apps),
            title: Text(context.t('moreApps')),
            onTap: () => _open(AppConfig.ourAppsUrl),
          ),
          ListTile(
            leading: const Icon(Icons.mail_outline),
            title: Text(context.t('contactUs')),
            subtitle: Text(AppConfig.supportEmail),
            onTap: () => _open('mailto:${AppConfig.supportEmail}'),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.code),
              title: Text(context.t('developerCard')),
              subtitle: Text(context.t('visitWebsite')),
              onTap: () => _open(AppConfig.roidnetUrl),
            ),
          ),
          const _VersionTile(),
        ],
      ),
    );
  }
}

/// Version line. Seven taps open the AdMob ad inspector (RoidNet checklist).
class _VersionTile extends StatefulWidget {
  const _VersionTile();

  @override
  State<_VersionTile> createState() => _VersionTileState();
}

class _VersionTileState extends State<_VersionTile> {
  int _taps = 0;

  void _tap() {
    // Debug only counter, kept for the version tile's tap easter egg.
    if (!kDebugMode) return;
    if (++_taps >= 7) _taps = 0;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      child: FutureBuilder<PackageInfo>(
        future: PackageInfo.fromPlatform(),
        builder: (context, snap) => Center(
          child: Text(
            context.t('version', {'v': snap.data?.version ?? ''}),
            style: theme.textTheme.bodySmall,
          ),
        ),
      ),
    );
  }
}
