// PAYWALL_SHOT=1 flutter test test/paywall_shot_test.dart -> build/pw/paywall.png
// Renders the paywall with the spec prices (previewOfferings hook) for App
// Store review reference. Skipped in the default test run.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:noorani_qaida/core/theme/app_theme.dart';
import 'package:noorani_qaida/features/paywall/paywall_page.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

Package _pkg(String id, PackageType t, double price, String ps) => Package(
  id,
  t,
  StoreProduct(id, 'd', id, price, ps, 'USD'),
  PresentedOfferingContext('default', null, null),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'paywall shot',
    skip: Platform.environment['PAYWALL_SHOT'] == null,
    (tester) async {
      final sdk = Platform.environment['FLUTTER_ROOT']!;
      Future<ByteData> f(String p) async =>
          File(p).readAsBytesSync().buffer.asByteData();
      final alm = FontLoader('Almarai')
        ..addFont(f('assets/fonts/almarai/Almarai-Regular.ttf'))
        ..addFont(f('assets/fonts/almarai/Almarai-Bold.ttf'));
      await alm.load();
      final icons = FontLoader('MaterialIcons')
        ..addFont(
          f(
            '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
          ),
        );
      await icons.load();

      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final y = _pkg('pro_yearly', PackageType.annual, 4.99, '\u00244.99');
      final l = _pkg('pro_lifetime', PackageType.lifetime, 9.99, '\u00249.99');
      final current = Offering(
        'default',
        'Pro',
        const {},
        [y, l],
        annual: y,
        lifetime: l,
      );
      final offerings = Offerings({'default': current}, current: current);

      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: const Locale('en'),
            theme: AppTheme.build(Brightness.light),
            home: PaywallPage(previewOfferings: offerings),
          ),
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.runAsync(() async {
        final b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final img = await b.toImage(pixelRatio: 2);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        File('build/pw/paywall.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(data!.buffer.asUint8List());
      });
    },
  );
}
