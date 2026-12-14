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

/// Reading position and bookmarks: the reader remembers where the learner
/// stopped and keeps the ayahs they mark.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  late GoRouter router;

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
    router = GoRouter.of(tester.element(find.byType(RepaintBoundary).first));
    router.go('/learn');
    await settle(tester);
    router.go('/surah/1');
    await settle(tester);
  }

  setUpAll(() {
    PurchaseService.disabled = true;
    AudioService.disabled = true;
  });

  setUpAll(() async {
    await QuranRepo.instance.load();
  });

  test('bookmarks and the last position are kept and validated', () async {
    SharedPreferences.setMockInitialValues({
      'bookmarks': ['2:255', 'bad', '200:1', '1:1'],
      'lastSurah': 999,
      'lastAyah': 3,
    });
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [prefsProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    final store = container.read(appProvider.notifier);

    expect(store.state.bookmarks, {'2:255', '1:1'});
    expect(store.state.lastSurah, 0);
    expect(store.state.lastAyah, 0);
    expect(store.bookmarksInOrder, [
      [1, 1],
      [2, 255],
    ]);

    store.toggleBookmark(2, 255);
    store.toggleBookmark(3, 7);
    expect(prefs.getStringList('bookmarks'), unorderedEquals(['1:1', '3:7']));

    store.markLastRead(3, 7);
    expect(prefs.getInt('lastSurah'), 3);
    expect(prefs.getInt('lastAyah'), 7);

    // Out-of-range values change nothing.
    store.markLastRead(0, 7);
    store.toggleBookmark(0, 1);
    expect(prefs.getInt('lastSurah'), 3);
    expect(prefs.getStringList('bookmarks'), unorderedEquals(['1:1', '3:7']));
  });

  testWidgets('opening a surah records the position and the list offers it', (
    tester,
  ) async {
    await openReader(tester);

    expect(prefs.getInt('lastSurah'), 1);
    expect(prefs.getInt('lastAyah'), 1);

    router.go('/read');
    await settle(tester);
    expect(find.text('Continue reading'), findsOneWidget);
    expect(find.text('Bookmarks'), findsOneWidget);
  });

  testWidgets('marking an ayah read moves the saved position', (tester) async {
    await openReader(tester);

    // Take a card that is not the first, find its own ayah number, and check
    // the saved position follows the tap rather than the default of 1.
    final circle = find.byIcon(Icons.radio_button_unchecked).at(1);
    final card = find.ancestor(of: circle, matching: find.byType(Card)).first;
    final label = tester
        .widgetList<Text>(
          find.descendant(of: card, matching: find.byType(Text)),
        )
        .map((t) => t.data)
        .firstWhere((d) => d != null && d.startsWith('Ayah '))!;
    final ayah = int.parse(label.split(' ').last);
    expect(ayah, greaterThan(1));

    // No scrolling here: the list builds lazily, so scrolling would change
    // which widget the index points at. The second card is on screen.
    await tester.tap(circle);
    await tester.pump();
    expect(prefs.getInt('lastAyah'), ayah);
  });

  testWidgets(
    'a bookmarked ayah shows on the bookmarks page and can be removed',
    (tester) async {
      await openReader(tester);

      await tester.tap(find.byIcon(Icons.bookmark_border).first);
      await tester.pump();
      expect(prefs.getStringList('bookmarks'), ['1:1']);

      router.go('/bookmarks');
      await settle(tester);
      expect(find.textContaining('Al-Faatiha'), findsWidgets);
      expect(find.byIcon(Icons.bookmark), findsOneWidget);

      await tester.tap(find.byIcon(Icons.bookmark));
      await tester.pump();
      expect(prefs.getStringList('bookmarks'), isEmpty);
      await settle(tester);
      expect(find.textContaining('No bookmarks yet'), findsOneWidget);
    },
  );
}
