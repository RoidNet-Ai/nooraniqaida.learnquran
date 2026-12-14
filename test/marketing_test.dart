@Tags(['screenshots'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Builds framed store screenshots and the 1024x500 feature graphic from the
/// PNGs made by screenshot_test.dart. Run:
///   flutter test --tags screenshots test/screenshot_test.dart
///   flutter test --tags screenshots test/marketing_test.dart
/// Output: store/screenshots/LANG/ and store/feature/LANG.png

const _green = Color(0xFF0F6B4F);
const _deep = Color(0xFF0A4636);
const _gold = Color(0xFFE0B140);

Future<void> _fonts() async {
  Future<void> load(String family, List<String> files) async {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(File(f).readAsBytes().then(ByteData.sublistView));
    }
    await l.load();
  }

  await load('Almarai', [
    for (final w in ['Regular', 'Bold', 'ExtraBold'])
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
}

String _font(String lang) => (lang == 'ar' || lang == 'ur')
    ? 'Almarai'
    : (lang == 'bn' ? 'NotoSansBengali' : 'NotoSans');

Future<ui.Image> _decode(WidgetTester tester, String path) async {
  return (await tester.runAsync(() async {
    final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
    return (await codec.getNextFrame()).image;
  }))!;
}

Future<void> _save(
  WidgetTester tester,
  GlobalKey key,
  String path,
  double ratio,
) async {
  final ro = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final img = await ro.toImage(pixelRatio: ratio);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_fonts);
  final spec = jsonDecode(
    File('test/marketing.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  const only = String.fromEnvironment('LANGS');

  for (final lang in (spec['langs'] as List).cast<String>()) {
    if (only.isNotEmpty && !only.split(',').contains(lang)) continue;
    final rtl = lang == 'ar' || lang == 'ur';
    final dir = rtl ? TextDirection.rtl : TextDirection.ltr;

    testWidgets('framed shots $lang', (tester) async {
      tester.view.physicalSize = const Size(1290, 2796);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      for (final s in (spec['shots'] as List).cast<Map<String, dynamic>>()) {
        final file = s['file'] as String;
        final name = file.replaceFirst('shot_', '');
        final src = File('test/goldens/${lang}_$name.png');
        if (!src.existsSync()) continue;
        final image = await _decode(tester, src.path);
        final key = GlobalKey();
        await tester.pumpWidget(
          Directionality(
            textDirection: dir,
            child: RepaintBoundary(
              key: key,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [_green, _deep],
                  ),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 56),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Text(
                        (s['text'] as Map)[lang] as String,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: _font(lang),
                          fontWeight: FontWeight.w800,
                          fontSize: 50,
                          height: 1.25,
                          color: const Color(0xFFFFF8E6),
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(width: 56, height: 4, color: _gold),
                    const SizedBox(height: 36),
                    Expanded(
                      child: ClipRect(
                        child: OverflowBox(
                          alignment: Alignment.topCenter,
                          maxHeight: 900,
                          child: Container(
                            width: 340,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(34),
                              border: Border.all(color: _gold, width: 3),
                              boxShadow: const [
                                BoxShadow(
                                  blurRadius: 30,
                                  color: Color(0x66000000),
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: RawImage(image: image, fit: BoxFit.fitWidth),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await _save(tester, key, 'store/screenshots/$lang/$name.png', 3.0);
      }
    });

    testWidgets('feature graphic $lang', (tester) async {
      tester.view.physicalSize = const Size(1024, 500);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final icon = await _decode(tester, 'assets/icon/icon.png');
      final key = GlobalKey();
      await tester.pumpWidget(
        Directionality(
          textDirection: dir,
          child: RepaintBoundary(
            key: key,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_green, _deep],
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 56),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(48),
                    child: RawImage(image: icon, width: 210, height: 210),
                  ),
                  const SizedBox(width: 40),
                  Expanded(
                    child: Text(
                      (spec['feature'] as Map)[lang] as String,
                      style: TextStyle(
                        fontFamily: _font(lang),
                        fontWeight: FontWeight.w800,
                        fontSize: 66,
                        height: 1.2,
                        color: const Color(0xFFFFF8E6),
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await _save(tester, key, 'store/feature/$lang.png', 1.0);
    });
  }
}
