import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:noorani_qaida/core/widgets.dart';

Future<BuildContext> _ctx(WidgetTester t, TextDirection d) async {
  late BuildContext c;
  await t.pumpWidget(
    Directionality(
      textDirection: d,
      child: Builder(
        builder: (context) {
          c = context;
          return const SizedBox();
        },
      ),
    ),
  );
  return c;
}

void main() {
  testWidgets('Arabic word slot is leading in RTL UI, trailing in LTR UI', (
    t,
  ) async {
    final rtl = await _ctx(t, TextDirection.rtl);
    expect(arabicLeading(rtl, 'في', 28), isNotNull);
    expect(arabicTrailing(rtl, 'في', 28), isNull);
    final ltr = await _ctx(t, TextDirection.ltr);
    expect(arabicLeading(ltr, 'في', 28), isNull);
    expect(arabicTrailing(ltr, 'في', 28), isNotNull);
  });

  testWidgets('Arabic word sits on the physical right edge in both UIs', (
    t,
  ) async {
    for (final d in TextDirection.values) {
      final c = await _ctx(t, d);
      await t.pumpWidget(
        Directionality(
          textDirection: d,
          child: MediaQuery(
            data: const MediaQueryData(),
            child: Material(
              child: SizedBox(
                width: 400,
                child: ListTile(
                  title: const Text('x'),
                  leading: arabicLeading(c, 'في', 28),
                  trailing: arabicTrailing(c, 'في', 28),
                ),
              ),
            ),
          ),
        ),
      );
      final box = t.getTopLeft(find.text('في'));
      expect(
        box.dx > 200,
        isTrue,
        reason: '$d: Arabic word must be on the right half',
      );
    }
  });
}
