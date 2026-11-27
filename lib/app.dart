import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/l10n/strings.dart';
import 'core/reminder_sync.dart';
import 'core/store/app_store.dart';
import 'core/theme/app_theme.dart';
import 'features/calculator/calculator_page.dart';
import 'features/onboarding/onboarding_page.dart';
import 'features/paywall/paywall_page.dart';
import 'features/result/result_page.dart';
import 'features/settings/settings_page.dart';
import 'features/splash/splash_page.dart';
import 'features/tools/crops_page.dart';
import 'features/tools/distribution_page.dart';
import 'features/tools/business_page.dart';
import 'features/tools/fitr_page.dart';
import 'features/tools/learn_page.dart';
import 'features/tools/tools_page.dart';
import 'features/tracker/tracker_page.dart';

final _router = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
    GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingPage()),
    GoRoute(path: '/result', builder: (_, _) => const ResultPage()),
    GoRoute(path: '/fitr', builder: (_, _) => const FitrPage()),
    GoRoute(path: '/business', builder: (_, _) => const BusinessPage()),
    GoRoute(path: '/crops', builder: (_, _) => const CropsPage()),
    GoRoute(path: '/learn', builder: (_, _) => const LearnPage()),
    GoRoute(
      path: '/paywall',
      builder: (_, s) => PaywallPage(welcome: s.extra == true),
    ),
    GoRoute(path: '/distribution', builder: (_, _) => const DistributionPage()),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _Shell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/home', builder: (_, _) => const CalculatorPage()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/tools', builder: (_, _) => const ToolsPage()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/tracker', builder: (_, _) => const TrackerPage()),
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

class ZakatApp extends ConsumerWidget {
  const ZakatApp({super.key});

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
                // Keeps phone-style layouts readable on tablets and iPad.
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
  void initState() {
    super.initState();
    // Re-plan reminders on launch, so next year's date is always queued.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final app = ProviderScope.containerOf(context).read(appProvider);
      if (app.reminders) syncReminders(context, app);
    });
  }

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
              icon: const Icon(Icons.calculate_outlined),
              selectedIcon: const Icon(Icons.calculate),
              label: context.t('navCalc'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.grid_view_outlined),
              selectedIcon: const Icon(Icons.grid_view_rounded),
              label: context.t('navTools'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.event_note_outlined),
              selectedIcon: const Icon(Icons.event_note),
              label: context.t('navTracker'),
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
