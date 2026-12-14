// On-device smoke test (Android emulator in CI, .github/workflows/
// emulator_test.yml). Covers the two fixes Muhammad reported:
// - lesson audio plays with NO false "Could not play audio" toast, even
//   when tiles are tapped in quick succession (superseding the previous
//   clip) and when Listen-to-all is stopped mid-sequence;
// - free lessons open and paid lessons stay locked for non-subscribers,
//   including direct route navigation.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:noorani_qaida/app.dart';
import 'package:noorani_qaida/core/services/audio_service.dart';
import 'package:noorani_qaida/core/services/purchase_service.dart';
import 'package:noorani_qaida/core/store/app_store.dart';
import 'package:noorani_qaida/data/quran_repo.dart';
import 'package:noorani_qaida/features/lesson/lesson_page.dart';
import 'package:noorani_qaida/features/paywall/paywall_page.dart';
import 'package:noorani_qaida/features/splash/splash_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await QuranRepo.instance.load();
    // Billing unavailable (as on RevenueCat init failure); entitlement is
    // toggled per step through the cached state.
    PurchaseService.disabled = true;
    AudioService.disabled = false; // real bundled clips on the emulator
  });

  Future<void> settle(WidgetTester tester, [int ms = 600]) async {
    await Future<void>.delayed(Duration(milliseconds: ms));
    await tester.pump();
  }

  void go(WidgetTester tester, String path) {
    final ctx = tester.element(find.byType(Scaffold).first);
    GoRouter.of(ctx).go(path);
  }

  Future<void> waitFor(
    WidgetTester tester,
    Finder finder, {
    String what = '',
  }) async {
    for (var i = 0; i < 40; i++) {
      await tester.pump();
      if (finder.evaluate().isNotEmpty) return;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data)
        .whereType<String>()
        .take(20)
        .join(' | ');
    fail('Timed out waiting for $what. Visible texts: $texts');
  }

  void expectNoAudioError() {
    expect(find.byType(SnackBar), findsNothing);
    expect(find.textContaining('Could not play audio'), findsNothing);
  }

  testWidgets('audio toast regression + free/paid gating', (tester) async {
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
    // Wait for the splash to hand over to the learn tab, so its delayed
    // navigation cannot override the routes below.
    for (
      var i = 0;
      i < 40 && find.byType(SplashPage).evaluate().isNotEmpty;
      i++
    ) {
      await settle(tester, 250);
    }
    expect(find.byType(SplashPage), findsNothing);

    // Subscriber: open Mixing the three vowels (lesson 6).
    PurchaseService.state.value = const ProState(pro: true);
    go(tester, '/lesson/6');
    await waitFor(tester, find.byType(LessonPage), what: 'lesson 6 page');
    expect(find.text('Mixing the three vowels'), findsOneWidget);

    // Tap tiles in quick succession: each tap supersedes the previous
    // clip. Audio must play and no error toast may appear.
    for (final label in ['ba', 'ta', 'tha', 'ja']) {
      await tester.tap(find.text(label).first);
      await settle(tester, 250);
    }
    await settle(tester, 2500);
    expectNoAudioError();

    // Listen to all, then stop it mid-sequence: still no error toast.
    await tester.tap(find.text('Listen to all'));
    await settle(tester, 1800);
    await tester.tap(find.text('Stop'));
    await settle(tester, 1500);
    expectNoAudioError();

    // Subscriber: a new expansion lesson (30, Reading Al-Fatiha) opens
    // and its ayah audio plays without an error toast.
    go(tester, '/lesson/30');
    await waitFor(tester, find.byType(LessonPage), what: 'lesson 30 page');
    expect(find.text('Reading Al-Fatiha'), findsOneWidget);
    await tester.tap(find.byType(InkWell).first);
    await settle(tester, 2500);
    expectNoAudioError();

    // Non-subscriber: paid lesson route goes to the paywall...
    // (free tier is lessons 1-11 of 34, so lesson 12 is paid)
    PurchaseService.state.value = const ProState();
    go(tester, '/lesson/12');
    await waitFor(tester, find.byType(PaywallPage), what: 'paywall');

    // ...while a free lesson opens and its audio plays without a toast.
    go(tester, '/lesson/5');
    await waitFor(tester, find.byType(LessonPage), what: 'lesson 5 page');
    await tester.tap(find.text('bu').first);
    await settle(tester, 400);
    await tester.tap(find.text('tu').first);
    await settle(tester, 2500);
    expectNoAudioError();

    // Settings: segmented theme control renders without broken labels.
    go(tester, '/settings');
    await waitFor(
      tester,
      find.byType(SegmentedButton<String>),
      what: 'settings segmented control',
    );
    expect(find.text('System'), findsOneWidget);
    try {
      final binding = IntegrationTestWidgetsFlutterBinding.instance;
      await binding.convertFlutterSurfaceToImage();
      await tester.pump();
      await binding.takeScreenshot('settings');
    } catch (_) {
      // Screenshot capture is evidence only; never fail the smoke test.
    }
  });
}
