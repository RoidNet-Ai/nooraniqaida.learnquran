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
import 'package:noorani_qaida/core/services/ad_service.dart';
import 'package:noorani_qaida/core/services/audio_service.dart';
import 'package:noorani_qaida/core/services/purchase_service.dart';
import 'package:noorani_qaida/core/store/app_store.dart';
import 'package:noorani_qaida/data/quran_repo.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Screenshots of the reader in a riwayah other than Hafs, to check the page
/// by eye. Run with:
///   flutter test --tags screenshots test/riwayah_shot_test.dart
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
  await load('NotoSans', [
    'assets/fonts/noto/NotoSans-Regular.ttf',
    'assets/fonts/noto/NotoSans-Bold.ttf',
  ]);
  await load('AmiriQuran', ['assets/fonts/amiri/AmiriQuran-Regular.ttf']);
  await load('KFGQPCHafs', ['assets/fonts/kfgqpc/KFGQPC-Hafs-V30.ttf']);
  await load('KFGQPCWarsh', ['assets/fonts/kfgqpc/KFGQPC-Warsh-V30.ttf']);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void _go(WidgetTester tester, String path) {
  final ctx = tester.element(find.byType(RepaintBoundary).first);
  GoRouter.of(ctx).go(path);
}

Future<void> _save(WidgetTester tester, String name) async {
  final ro = tester.renderObject(find.byType(RepaintBoundary).first)
      as RenderRepaintBoundary;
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
    AdService.disabled = true;
    PurchaseService.disabled = true;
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
    await QuranRepo.instance.loadRiwayah('warsh');
  });

  testWidgets('reader in Warsh', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'onboarded': true,
      'langCode': 'en',
      'themeCode': 'light',
      'riwayah': 'warsh',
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
    _go(tester, '/surah/2');
    await _settle(tester);
    await _save(tester, 'warsh_surah2');
    _go(tester, '/settings');
    await _settle(tester);
    await _save(tester, 'warsh_settings');
  });
}
