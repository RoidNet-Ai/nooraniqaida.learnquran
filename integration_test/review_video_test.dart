// App Review screen-recording driver (Guideline 2.1 information request).
// Drives the real UI with human-like pauses: launch -> lessons -> free
// lesson with audio tiles + Listen to all -> locked lesson -> paywall ->
// alphabet chart -> Quran reader -> back home. Recorded externally by
// .github/workflows/review_video.yml via simctl recordVideo.
// The walker prints its progress on purpose: the only reader of these lines is the
// CI log of the recording run, and debugPrint would throttle them. Every print below
// is a step marker a person reads when a capture stops early.
// ignore_for_file: avoid_print

import 'dart:ui' show SemanticsAction;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:noorani_qaida/app.dart';
import 'package:noorani_qaida/core/services/audio_service.dart';
import 'package:noorani_qaida/core/services/purchase_service.dart';
import 'package:noorani_qaida/core/store/app_store.dart';
import 'package:noorani_qaida/data/quran_repo.dart';
import 'package:noorani_qaida/features/splash/splash_page.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await QuranRepo.instance.load();
    // Real free/paid gating for a non-subscriber; paywall and locks are
    // the genuine ones a reviewer sees.
    PurchaseService.disabled = true;
    PurchaseService.state.value = const ProState();
    // Paywall renders the real current store prices (yearly $19.99,
    // lifetime $39.99) through the preview hook; the simulator has no
    // store account, so live offerings cannot load there.
    Package pkg(String id, PackageType t, double price, String ps) => Package(
      id,
      t,
      StoreProduct(id, 'Noorani Qaida Pro', id, price, ps, 'USD'),
      PresentedOfferingContext('default', null, null),
    );
    final y = pkg('pro_yearly', PackageType.annual, 19.99, '\u002419.99');
    final l = pkg('pro_lifetime', PackageType.lifetime, 39.99, '\u002439.99');
    final current = Offering(
      'default',
      'Pro',
      const {},
      [y, l],
      annual: y,
      lifetime: l,
    );
    PurchaseService.offeringsOverride = () async =>
        Offerings({'default': current}, current: current);
    AudioService.disabled = false;
  });

  Future<void> pause(WidgetTester tester, int ms) async {
    await Future<void>.delayed(Duration(milliseconds: ms));
    await tester.pump();
  }

  Future<void> waitFor(WidgetTester tester, Finder f, String what) async {
    for (var i = 0; i < 60; i++) {
      await tester.pump();
      if (f.evaluate().isNotEmpty) return;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    fail('Timed out waiting for $what');
  }

  // Programmatic smooth scrolling: no pointer events at all, so the
  // simulator shows no touch-indicator crosshair in the recording.
  // Varied durations/curves keep the movement human.
  var scrollCount = 0;
  Future<void> scroll(WidgetTester tester, double dy) async {
    final state = tester.state<ScrollableState>(find.byType(Scrollable).first);
    final pos = state.position;
    final target = (pos.pixels - dy).clamp(0.0, pos.maxScrollExtent);
    scrollCount++;
    final ms = 750 + (scrollCount % 3) * 180;
    // ignore: unawaited_futures
    pos.animateTo(
      target,
      duration: Duration(milliseconds: ms),
      curve: Curves.easeOutCubic,
    );
    await Future<void>.delayed(Duration(milliseconds: ms + 120));
    await tester.pump();
    await pause(tester, 1500 + (scrollCount % 2) * 350);
  }

  Future<void> scrollToText(WidgetTester tester, String text) async {
    for (var i = 0; i < 25; i++) {
      if (find.text(text).hitTestable().evaluate().isNotEmpty) return;
      await scroll(tester, -340);
    }
    fail('Could not scroll to $text');
  }

  // Semantics tap: invokes the accessibility tap action, so no pointer
  // event and no simulator touch-indicator crosshair in the recording.
  Future<void> tapF(WidgetTester tester, Finder finder) async {
    await pause(tester, 650);
    final handle = tester.ensureSemantics();
    final node = tester.getSemantics(finder.first);
    print('STEP tapF node=${node.id} label=${node.label}');
    node.owner!.performAction(node.id, SemanticsAction.tap);
    handle.dispose();
    await tester.pump();
  }

  Future<void> tapNav(WidgetTester tester, String label) async {
    await tapF(tester, find.text(label).first);
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tapF(tester, find.text(text).first);
    await pause(tester, 2200);
  }

  testWidgets('app review walkthrough', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarded', true);
    await prefs.setString('langCode', 'en');
    await prefs.setString('themeCode', 'light');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [prefsProvider.overrideWithValue(prefs)],
        child: const NooraniApp(),
      ),
    );
    // Splash, then home (Learn tab).
    print('STEP SplashPage)');
    await waitFor(tester, find.byType(SplashPage), 'splash');
    await pause(tester, 1200);
    await waitFor(tester, find.text('The 28 letters'), 'lesson list');
    await pause(tester, 3000);

    // Browse the lesson list like a new user.
    print('STEP tester, -520);');
    await scroll(tester, -520);
    await scroll(tester, -520);
    await scroll(tester, 1040);

    // Open a free lesson and play several audio tiles.
    print('STEP Mixing');
    await scrollToText(tester, 'Mixing the three vowels');
    await pause(tester, 1800);
    await tapText(tester, 'Mixing the three vowels');
    print('STEP Listen to all)');
    await waitFor(tester, find.text('Listen to all'), 'lesson page');
    await pause(tester, 2600);
    for (final label in ['ba', 'ta', 'tha', 'ja']) {
      await tapF(tester, find.text(label).first);
      await pause(tester, 2300);
    }
    await scroll(tester, -420);
    await scroll(tester, 420);

    // Listen to all, let it play a few items, then stop.
    print('STEP tester, Listen to all)');
    await tapText(tester, 'Listen to all');
    await pause(tester, 4200);
    await tapF(tester, find.text('Stop').first);
    await pause(tester, 2200);

    // Back to the list, scroll to a locked lesson and open the paywall.
    print('STEP )');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pump();
    await pause(tester, 2400);
    await scrollToText(tester, 'Shaddah: doubled letters');
    await pause(tester, 2000);
    await tapText(tester, 'Shaddah: doubled letters');
    print('STEP Noorani Qaida Pro)');
    await waitFor(tester, find.text('Noorani Qaida Pro'), 'paywall');
    await pause(tester, 3200);
    await scroll(tester, -560);
    await scroll(tester, -560);
    await pause(tester, 1200);
    await scroll(tester, 1120);
    await tapF(tester, find.byIcon(Icons.close).first);
    await pause(tester, 2600);

    // Alphabet chart, then the Quran reader, then back home.
    print('STEP Letters)');
    await tapNav(tester, 'Letters');
    await pause(tester, 3200);
    await scroll(tester, -520);
    print('STEP Read)');
    await tapNav(tester, 'Read');
    await pause(tester, 3200);
    await scroll(tester, -520);
    print('STEP Learn)');
    await tapNav(tester, 'Learn');
    await pause(tester, 3000);
  });
}
