@Tags(['screenshots'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:noorani_qaida/app.dart';
import 'package:noorani_qaida/core/l10n/strings.dart';
import 'package:noorani_qaida/core/services/audio_service.dart';
import 'package:noorani_qaida/core/services/purchase_service.dart';
import 'package:noorani_qaida/core/store/app_store.dart';
import 'package:noorani_qaida/data/quran_repo.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Store screenshots. Run locally with:
///   flutter test --tags screenshots test/screenshot_test.dart
///   (optional) --dart-define=LANGS=en,ur
/// Output lands in test/goldens/ (excluded from CI).

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(File(f).readAsBytes().then(ByteData.sublistView));
    }
    await l.load();
  }

  await load('MaterialIcons', ['test/fonts/MaterialIcons-Regular.otf']);
  await load('Almarai', [
    for (final w in ['Light', 'Regular', 'Bold', 'ExtraBold'])
      'assets/fonts/almarai/Almarai-$w.ttf',
  ]);
  await load('NotoSansBengali', [
    'assets/fonts/noto/NotoSansBengali-Regular.ttf',
    'assets/fonts/noto/NotoSansBengali-Bold.ttf',
  ]);
  await load('NotoSans', [
    'assets/fonts/noto/NotoSans-Regular.ttf',
    'assets/fonts/noto/NotoSans-Bold.ttf',
  ]);
  await load('AmiriQuran', ['assets/fonts/amiri/AmiriQuran-Regular.ttf']);
  await load('KFGQPCHafs', ['assets/fonts/kfgqpc/KFGQPC-Hafs-V30.ttf']);
}

Future<void> _pump(WidgetTester tester, String lang) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    'onboarded': true,
    'langCode': lang,
    'themeCode': 'light',
  });
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: const NooraniApp(),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1800));
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void _go(WidgetTester tester, String path) {
  final ctx = tester.element(find.byType(RepaintBoundary).first);
  GoRouter.of(ctx).go(path);
}

Future<void> _shot(WidgetTester tester, String path, String name) async {
  _go(tester, path);
  await _settle(tester);
  await _save(tester, name);
}

Future<void> _save(WidgetTester tester, String name) async {
  final ro = tester.renderObject(
    find.byType(RepaintBoundary).first,
  ) as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 3.0);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    final f = File('test/goldens/$name.png')..createSync(recursive: true);
    f.writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    PurchaseService.disabled = true;
    setUpAll(_loadDeclaredFonts);
    AudioService.disabled = true;
  });
  setUpAll(_loadFonts);
  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/package_info'),
          (call) async => <String, dynamic>{
            'appName': 'Noorani',
            'packageName': 'com.roidnet.nooraniqaida.learnquran',
            'version': '1.0.0',
            'buildNumber': '1',
          },
        );
    await QuranRepo.instance.load();
  });

  const only = String.fromEnvironment('LANGS');
  for (final l in supportedLangCodes) {
    if (only.isNotEmpty && !only.split(',').contains(l)) continue;
    testWidgets('screens $l', (tester) async {
      await _pump(tester, l);
      _go(tester, '/learn'); // the router is global across tests
      await _settle(tester);
      await _save(tester, '${l}_learn');
      await _shot(tester, '/alphabet', '${l}_alphabet');
      await _shot(tester, '/lesson/3', '${l}_lesson3');
      await _shot(tester, '/lesson/14', '${l}_lesson14');
      await _shot(tester, '/words', '${l}_words');
      await _shot(tester, '/words/core', '${l}_core');
      await _shot(tester, '/words/set/0', '${l}_set0');
      await _shot(tester, '/words/msa', '${l}_msa');
      await _shot(tester, '/words/msa/1', '${l}_msa1');
      await _shot(tester, '/read', '${l}_read');
      await _shot(tester, '/surah/1', '${l}_surah1');
      await _shot(tester, '/surah/112', '${l}_surah112');
      await _shot(tester, '/surah/2', '${l}_surah2');
      await _shot(tester, '/settings', '${l}_settings');
      await _shot(tester, '/paywall', '${l}_paywall');
      _go(tester, '/lesson/3');
      await _settle(tester);
      await tester.scrollUntilVisible(
        find.text(allStrings[l]!['practice']!),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await _settle(tester);
      await tester.tap(find.text(allStrings[l]!['practice']!));
      await _settle(tester);
      await _save(tester, '${l}_quiz');
      _go(tester, '/learn'); // leave the global router on a plain route
      await _settle(tester);
    });
  }
}

/// Register every family the app declares in pubspec.yaml.
///
/// The loader above lists families by hand, so a family the theme names but that
/// list never mentions renders as Ahem in a headless capture: a solid block where
/// the text should be, with nothing failing. This walks pubspec instead, so a
/// family added to the theme is registered the moment it is declared.
Future<void> _loadDeclaredFonts() async {
  final lines = File('pubspec.yaml').readAsLinesSync();
  String? family;
  for (final line in lines) {
    final fam = RegExp(r'^\s*-\s*family:\s*(\S+)').firstMatch(line);
    if (fam != null) {
      family = fam.group(1);
      continue;
    }
    final asset = RegExp(r'^\s*-\s*asset:\s*(\S+)').firstMatch(line);
    if (asset != null && family != null) {
      final loader = FontLoader(family);
      loader.addFont(
        Future.value(
          File(asset.group(1)!).readAsBytesSync().buffer.asByteData(),
        ),
      );
      await loader.load();
    }
  }
}
