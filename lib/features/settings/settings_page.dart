import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/ad_service.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/firebase_boot.dart';
import '../../core/services/purchase_service.dart';
import '../../core/store/app_store.dart';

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

  Future<void> _feedback(BuildContext context) async {
    final ctrl = TextEditingController();
    final send = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.t('feedbackTitle')),
        content: TextField(
          controller: ctrl,
          maxLines: 5,
          maxLength: 1000,
          decoration: InputDecoration(hintText: ctx.t('feedbackHint')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.t('feedbackCancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.t('feedbackSend')),
          ),
        ],
      ),
    );
    final text = ctrl.text.trim();
    if (send != true || text.isEmpty || !context.mounted) return;
    final lang = Localizations.localeOf(context).languageCode;
    var ok = false;
    if (FirebaseBoot.ready) {
      try {
        final info = await PackageInfo.fromPlatform();
        await FirebaseFirestore.instance
            .collection(AppConfig.feedbackCollection)
            .add({
              'message': text,
              'package': AppConfig.packageName,
              'version': info.version,
              'lang': lang,
              'createdAt': FieldValue.serverTimestamp(),
            });
        ok = true;
      } catch (_) {}
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.t(ok ? 'feedbackSent' : 'feedbackFailed')),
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
                child: Text(context.t('systemDefault')),
              ),
              for (final c in supportedLangCodes)
                DropdownMenuItem(value: c, child: Text(langNativeNames[c]!)),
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
          FutureBuilder<bool>(
            future: AdService.privacyOptionsRequired(),
            builder: (context, snap) => snap.data == true
                ? ListTile(
                    leading: const Icon(Icons.ads_click),
                    title: Text(context.t('adPrivacy')),
                    onTap: AdService.showPrivacyOptions,
                  )
                : const SizedBox.shrink(),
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
          ListTile(
            leading: const Icon(Icons.feedback_outlined),
            title: Text(context.t('feedbackTitle')),
            onTap: () => _feedback(context),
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
          FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (context, snap) => Center(
              child: Text(
                context.t('version', {'v': snap.data?.version ?? ''}),
                style: theme.textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
