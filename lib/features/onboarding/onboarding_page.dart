import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/pickers.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/zakat/zakat_engine.dart';

class OnboardingPage extends ConsumerWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final basis = ref.watch(appProvider.select((s) => s.input.basis));
    final store = ref.read(appProvider.notifier);

    Widget basisTile(NisabBasis b, String title, String sub) => Card(
      child: RadioListTile<NisabBasis>(
        value: b,
        // ignore: deprecated_member_use
        groupValue: basis,
        // ignore: deprecated_member_use
        onChanged: (v) => store.updateInput((i) => i.copyWith(basis: v)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(sub),
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 12),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.seed,
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.nightlight_round,
                color: AppColors.goldSoft,
                size: 40,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              context.t('welcomeTitle'),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.t('welcomeBody'),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              context.t('chooseLanguage'),
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            const LanguagePicker(),
            const SizedBox(height: 20),
            const CurrencyPicker(),
            const SizedBox(height: 20),
            Text(context.t('nisabBasis'), style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            basisTile(
              NisabBasis.silver,
              context.t('basisSilver'),
              context.t('basisSilverSub'),
            ),
            const SizedBox(height: 8),
            basisTile(
              NisabBasis.gold,
              context.t('basisGold'),
              context.t('basisGoldSub'),
            ),
            const SizedBox(height: 16),
            Text(
              context.t('disclaimer'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                store.completeOnboarding();
                context.go('/home');
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(context.t('getStarted')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
