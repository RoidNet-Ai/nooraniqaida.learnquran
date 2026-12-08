import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/store/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/back_scope.dart';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final _controller = PageController();
  int _page = 0;

  static const _icons = [
    Icons.abc,
    Icons.local_fire_department,
    Icons.menu_book,
  ];

  Future<void> _finish() async {
    ref.read(appProvider.notifier).completeOnboarding();
    // Last step of onboarding is the paywall; after it, the app.
    await context.push('/paywall');
    if (mounted) context.go('/learn');
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final store = ref.read(appProvider.notifier);
    final last = _page == 2;
    return BackScope(
      message: context.t('pressBackAgain'),
      onBack: () {
        if (_page == 0) return false;
        _controller.previousPage(
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
        return true;
      },
      child: Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: DropdownButton<String>(
                  value: app.langCode == 'system' ? context.lang : app.langCode,
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final c in supportedLangCodes)
                      DropdownMenuItem(
                        value: c,
                        child: Text(langNativeNames[c]!),
                      ),
                  ],
                  onChanged: (v) => store.setLang(v!),
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  for (var i = 0; i < 3; i++)
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(_icons[i], size: 96, color: AppColors.seed),
                          const SizedBox(height: 28),
                          Text(
                            context.t('ob${i + 1}Title'),
                            style: Theme.of(context).textTheme.headlineSmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            context.t('ob${i + 1}Body'),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 3; i++)
                  Container(
                    margin: const EdgeInsets.all(4),
                    width: i == _page ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page
                          ? AppColors.seed
                          : AppColors.chipNeutral,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  TextButton(
                    onPressed: _finish,
                    child: Text(context.t('skip')),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: last
                        ? _finish
                        : () => _controller.nextPage(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOut,
                          ),
                    child: Text(context.t(last ? 'start' : 'nextBtn')),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}
