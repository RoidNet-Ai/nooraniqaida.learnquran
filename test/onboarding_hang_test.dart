// The last onboarding button must reach the app even when the store never
// answers. The paywall is pushed on top of the app and never awaited, so no
// navigation result can hold the user on the onboarding screen.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:noorani_qaida/core/services/purchase_service.dart';
import 'package:noorani_qaida/core/store/app_store.dart';
import 'package:noorani_qaida/features/onboarding/onboarding_page.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('onboarding reaches the app while the store never answers', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({'langCode': 'en'});
    final prefs = await SharedPreferences.getInstance();
    // A store call that never returns, the way a stalled network does.
    PurchaseService.offeringsOverride = () => Completer<Offerings?>().future;
    addTearDown(() => PurchaseService.offeringsOverride = null);
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final router = GoRouter(
      initialLocation: '/onboarding',
      routes: [
        GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingPage()),
        GoRoute(
          path: '/learn',
          builder: (_, _) => const Scaffold(body: Text('LEARN')),
        ),
        GoRoute(
          path: '/paywall',
          builder: (_, _) => const Scaffold(body: Text('PAYWALL')),
        ),
      ],
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [prefsProvider.overrideWithValue(prefs)],
        child: MaterialApp.router(
          locale: const Locale('en'),
          routerConfig: router,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    await t.tap(find.byType(FilledButton));
    // A few frames only: nowhere near the 5s cap on the store call.
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('LEARN'), findsOneWidget);
    expect(find.text('PAYWALL'), findsNothing);
    // Let the capped store call give up: still no paywall, still on the app.
    await t.pump(const Duration(seconds: 6));
    expect(find.text('LEARN'), findsOneWidget);
    expect(find.text('PAYWALL'), findsNothing);
  });

  testWidgets('the paywall still opens on top of the app when plans load', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({'langCode': 'en'});
    final prefs = await SharedPreferences.getInstance();
    final y = Package(
      'pro_yearly',
      PackageType.annual,
      StoreProduct('pro_yearly', 'd', 'pro_yearly', 4.99, r'$4.99', 'USD'),
      PresentedOfferingContext('default', null, null),
    );
    final current = Offering('default', 'Pro', const {}, [y], annual: y);
    PurchaseService.offeringsOverride =
        () async => Offerings({'default': current}, current: current);
    addTearDown(() => PurchaseService.offeringsOverride = null);
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final router = GoRouter(
      initialLocation: '/onboarding',
      routes: [
        GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingPage()),
        GoRoute(
          path: '/learn',
          builder: (_, _) => const Scaffold(body: Text('LEARN')),
        ),
        GoRoute(
          path: '/paywall',
          builder: (_, _) => const Scaffold(body: Text('PAYWALL')),
        ),
      ],
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [prefsProvider.overrideWithValue(prefs)],
        child: MaterialApp.router(
          locale: const Locale('en'),
          routerConfig: router,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    // The app was reached first, then the paywall opened on top of it.
    expect(find.text('PAYWALL'), findsOneWidget);
  });
}
