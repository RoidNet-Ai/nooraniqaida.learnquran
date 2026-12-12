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
    final ctx = tester.element(find.byType(RepaintBoundary).first);
    GoRouter.of(ctx).go(path);
  }

  void expectNoAudioError() {
    expect(find.byType(SnackBar), findsNothing);
    expect(find.textContaining('Could not play audio'), findsNothing);
  }

  testWidgets('audio toast regression + free/paid gating', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarded': true,
      'langCode': 'en',
      'themeCode': 'light',
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [prefsProvider.overrideWithValue(prefs)],
        child: const NooraniApp(),
      ),
    );
    await settle(tester, 2500); // splash

    // Subscriber: open Mixing the three vowels (lesson 6).
    PurchaseService.state.value = const ProState(pro: true);
    go(tester, '/lesson/6');
    await settle(tester, 1000);
    expect(find.byType(LessonPage), findsOneWidget);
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

    // Non-subscriber: paid lesson route goes to the paywall...
    PurchaseService.state.value = const ProState();
    go(tester, '/lesson/6');
    await settle(tester, 1000);
    expect(find.byType(PaywallPage), findsOneWidget);

    // ...while a free lesson opens and its audio plays without a toast.
    go(tester, '/lesson/5');
    await settle(tester, 1000);
    expect(find.byType(LessonPage), findsOneWidget);
    await tester.tap(find.text('bu').first);
    await settle(tester, 400);
    await tester.tap(find.text('tu').first);
    await settle(tester, 2500);
    expectNoAudioError();
  });
}
