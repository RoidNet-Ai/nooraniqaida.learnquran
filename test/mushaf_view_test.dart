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

/// The mushaf page view: which page an ayah is on, and the reader switch.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUpAll(() {
    PurchaseService.disabled = true;
    AudioService.disabled = true;
  });

  setUpAll(() async {
    await QuranRepo.instance.load();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
  }

  Future<GoRouter> openReader(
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
    final router = GoRouter.of(
      tester.element(find.byType(RepaintBoundary).first),
    );
    router.go('/learn');
    await settle(tester);
    return router;
  }

  test('an ayah maps to the page it starts on', () {
    final repo = QuranRepo.instance;
    expect(repo.pageCount, 604);
    expect(repo.pageForAyah(1, 1), 1);
    expect(repo.pageForAyah(1, 7), 1);
    expect(repo.pageForAyah(2, 1), 2);
    expect(repo.pageForAyah(2, 142), 22);
    expect(repo.pageForAyah(2, 255), 42);
    expect(repo.pageForAyah(18, 1), 293);
    expect(repo.pageForAyah(114, 6), 604);
    // Out of range asks answer null rather than a wrong page.
    expect(repo.pageForAyah(115, 1), isNull);
    expect(repo.pageForAyah(1, 8), isNull);
  });

  test('the reader view is saved and validated', () async {
    SharedPreferences.setMockInitialValues({'readerView': 'pages'});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [prefsProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    final store = container.read(appProvider.notifier);
    expect(store.state.readerView, 'pages');

    store.setReaderView('scroll');
    expect(store.state.readerView, 'pages');
    store.setReaderView('ayahs');
    expect(prefs.getString('readerView'), 'ayahs');
  });

  testWidgets('the reader switches to pages and back', (tester) async {
    final router = await openReader(tester);
    router.go('/surah/2');
    await settle(tester);

    // The page counter carries LRI..PDI so it keeps its order in Arabic.
    String counter(int page) => '\u2066$page / 604\u2069';

    // The ayah list first, with its controls.
    expect(find.text('Speed'), findsOneWidget);
    expect(find.text(counter(1)), findsNothing);

    await tester.tap(find.byTooltip('Pages'));
    await settle(tester);
    expect(prefs.getString('readerView'), 'pages');
    // Surah 2 starts on page 2, so the page view opens there.
    expect(find.text(counter(2)), findsOneWidget);
    expect(find.text('Speed'), findsNothing);

    await tester.tap(find.byTooltip('Ayah list'));
    await settle(tester);
    expect(prefs.getString('readerView'), 'ayahs');
    expect(find.text('Speed'), findsOneWidget);
  });

  testWidgets('opening surah 1 in pages opens page 1, not the last page', (
    tester,
  ) async {
    final router = await openReader(tester, saved: {'readerView': 'pages'});
    router.go('/surah/1');
    await settle(tester);
    expect(find.text('\u20661 / 604\u2069'), findsOneWidget);
    expect(find.text('\u20662 / 604\u2069'), findsNothing);
  });

  testWidgets('moving from one surah to another moves the page too', (
    tester,
  ) async {
    final router = await openReader(tester, saved: {'readerView': 'pages'});
    router.go('/surah/2');
    await settle(tester);
    expect(find.text('\u20662 / 604\u2069'), findsOneWidget);

    router.go('/surah/1');
    await settle(tester);
    expect(find.text('\u20661 / 604\u2069'), findsOneWidget);
  });
}
