import 'features/words/msa_page.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/l10n/strings.dart';
import 'core/store/app_store.dart';
import 'core/theme/app_theme.dart';
import 'features/alphabet/alphabet_page.dart';
import 'features/learn/learn_page.dart';
import 'features/lesson/lesson_page.dart';
import 'features/onboarding/onboarding_page.dart';
import 'features/paywall/paywall_page.dart';
import 'features/quiz/quiz_page.dart';
import 'features/settings/settings_page.dart';
import 'features/splash/splash_page.dart';
import 'features/surah/bookmarks_page.dart';
import 'features/surah/surah_pages.dart';
import 'features/words/words_page.dart';

final _router = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
    GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingPage()),
    GoRoute(
      path: '/paywall',
      builder: (_, s) => PaywallPage(welcome: s.extra == 'welcome'),
    ),
    GoRoute(
      path: '/lesson/:n',
      builder: (_, s) => LessonPage(n: int.parse(s.pathParameters['n']!)),
    ),
    // The quiz needs the QuizArgs it was pushed with. A route can be
    // re-resolved without them - a restore after the app was killed, a deep
    // link, a shell rebuild - and a null assertion there throws while the page
    // builds, which is the grey screen. Show the lesson list instead.
    GoRoute(
      path: '/quiz',
      builder: (_, s) => s.extra is QuizArgs
          ? QuizPage(args: s.extra! as QuizArgs)
          : const LearnPage(),
    ),
    GoRoute(path: '/words/core', builder: (_, _) => const CoreWordsPage()),
    GoRoute(path: '/words/msa', builder: (_, _) => const MsaPage()),
    GoRoute(
      path: '/words/msa/:i',
      builder: (_, s) => MsaTopicPage(index: int.parse(s.pathParameters['i']!)),
    ),
    GoRoute(
      path: '/words/set/:i',
      builder: (_, s) => WordSetPage(index: int.parse(s.pathParameters['i']!)),
    ),
    GoRoute(
      path: '/surah/:n',
      builder: (_, s) => SurahReaderPage(
        number: int.parse(s.pathParameters['n']!),
        initialAyah: int.tryParse(s.uri.queryParameters['ayah'] ?? ''),
      ),
    ),
    GoRoute(path: '/bookmarks', builder: (_, _) => const BookmarksPage()),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _Shell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/learn', builder: (_, _) => const LearnPage()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/alphabet', builder: (_, _) => const AlphabetPage()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/words', builder: (_, _) => const WordsPage()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/read', builder: (_, _) => const SurahListPage()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
          ],
        ),
      ],
    ),
  ],
);

class NooraniApp extends ConsumerWidget {
  const NooraniApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final mode = switch (app.themeCode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    return MaterialApp.router(
      routerConfig: _router,
      onGenerateTitle: (c) => c.t('appName'),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(Brightness.light),
      darkTheme: AppTheme.build(Brightness.dark),
      themeMode: mode,
      locale: app.langCode == 'system' ? null : Locale(app.langCode),
      supportedLocales: [for (final c in supportedLangCodes) Locale(c)],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(app.textScale)),
        child: Theme(
          data: AppTheme.forLang(
            Theme.of(context),
            context.lang,
            nastaliq: app.nastaliq,
          ),
          child: ColoredBox(
            color: Theme.of(context).colorScheme.surface,
            child: Center(
              child: ConstrainedBox(
                // Keeps phone-style layouts readable on tablets.
                constraints: const BoxConstraints(maxWidth: 720),
                child: child!,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Shell extends StatefulWidget {
  const _Shell({required this.shell});
  final StatefulNavigationShell shell;

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  DateTime? _lastBack;

  @override
  Widget build(BuildContext context) {
    final shell = widget.shell;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (shell.currentIndex != 0) {
          shell.goBranch(0);
          return;
        }
        final now = DateTime.now();
        if (_lastBack == null ||
            now.difference(_lastBack!) > const Duration(seconds: 2)) {
          _lastBack = now;
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              SnackBar(
                content: Text(context.t('pressBackAgain')),
                duration: const Duration(seconds: 2),
              ),
            );
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        body: shell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (i) =>
              shell.goBranch(i, initialLocation: i == shell.currentIndex),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.school_outlined),
              selectedIcon: const Icon(Icons.school),
              label: context.t('navLearn'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.abc),
              label: context.t('navAlphabet'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.translate),
              label: context.t('navWords'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              selectedIcon: const Icon(Icons.menu_book),
              label: context.t('navRead'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings),
              label: context.t('navSettings'),
            ),
          ],
        ),
      ),
    );
  }
}
