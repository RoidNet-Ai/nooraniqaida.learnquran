// Segmented theme control must not break words at narrow width and large
// text scale, in the longest-label locale and in Arabic RTL.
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    PurchaseService.disabled = true;
    AudioService.disabled = true;
    await QuranRepo.instance.load();
  });

  for (final lang in ['es', 'ar', 'de', 'ur']) {
    testWidgets('settings segmented labels intact ($lang)', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({
        'onboarded': true,
        'langCode': lang,
        'themeCode': 'system',
        'textScale': 1.4,
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [prefsProvider.overrideWithValue(prefs)],
          child: const NooraniApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1800));
      final ctx = tester.element(find.byType(Scaffold).first);
      GoRouter.of(ctx).go('/settings');
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
      // Settings is a lazy ListView: scroll the theme control into view.
      await tester.scrollUntilVisible(
        find.byType(SegmentedButton<String>),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(find.byType(SegmentedButton<String>), findsOneWidget);
      // No overflow/render exception at 320px wide and 1.4x text.
      expect(tester.takeException(), isNull);
      // Every segment label stays on one line (no broken words).
      final segmented = find.byType(SegmentedButton<String>);
      for (final text in tester.widgetList<Text>(
        find.descendant(of: segmented, matching: find.byType(Text)),
      )) {
        expect(text.maxLines, 1, reason: '$lang ${text.data}');
        expect(text.softWrap, isFalse, reason: '$lang ${text.data}');
      }
    });
  }
}
