import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:noorani_qaida/app.dart';
import 'package:noorani_qaida/core/services/audio_service.dart';
import 'package:noorani_qaida/core/services/purchase_service.dart';
import 'package:noorani_qaida/core/store/app_store.dart';
import 'package:noorani_qaida/data/quran_repo.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The reader's speed and per-ayah repeat controls are the first thing a
/// learner reaches for, so they are tested on the real page.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
  }

  Future<void> openReader(
    WidgetTester tester, {
    Map<String, Object> saved = const {},
  }) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'onboarded': true,
      'langCode': 'en',
      'themeCode': 'light',
      ...saved,
    });
    prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [prefsProvider.overrideWithValue(prefs)],
        child: const NooraniApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    await settle(tester);
    final router = GoRouter.of(tester.element(find.byType(RepaintBoundary).first));
    router.go('/learn');
    await settle(tester);
    router.go('/surah/1');
    await settle(tester);
  }

  // The page isolates the label (LRI..PDI) so it keeps its order in Arabic.
  String chip(String label) => '\u2066$label\u2069';

  bool selected(WidgetTester tester, String label) => tester
      .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, chip(label)))
      .selected;

  setUpAll(() {
    PurchaseService.disabled = true;
    AudioService.disabled = true;
  });

  setUpAll(() async {
    await QuranRepo.instance.load();
  });

  testWidgets('the reader shows speed and repeat, and saves the choice',
      (tester) async {
    await openReader(tester);

    expect(find.text('Speed'), findsOneWidget);
    expect(find.text('Repeat'), findsOneWidget);
    for (final s in AppStore.speeds) {
      final label = s == s.roundToDouble() ? '${s.toInt()}\u00d7' : '$s\u00d7';
      expect(find.widgetWithText(ChoiceChip, chip(label)), findsOneWidget);
    }
    expect(selected(tester, '1\u00d7'), isTrue);

    await tester.tap(find.widgetWithText(ChoiceChip, chip('1.25\u00d7')));
    await tester.pump();
    expect(prefs.getDouble('playbackSpeed'), 1.25);
    expect(selected(tester, '1.25\u00d7'), isTrue);

    await tester.tap(find.widgetWithText(ChoiceChip, chip('3\u00d7')));
    await tester.pump();
    expect(prefs.getInt('repeatAyah'), 3);
    expect(selected(tester, '3\u00d7'), isTrue);
  });

  testWidgets('a saved speed and repeat come back selected', (tester) async {
    await openReader(
      tester,
      saved: {'playbackSpeed': 0.75, 'repeatAyah': 5},
    );

    expect(selected(tester, '0.75\u00d7'), isTrue);
    expect(selected(tester, '5\u00d7'), isTrue);
  });
}
