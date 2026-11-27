import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:noorani_qaida/data/arabic.dart';

void main() {
  test('segments plain words', () {
    final cases = {
      'قَالَ': 'qā-la',
      'مِن': 'min',
      'ذَٰلِكَ': 'dhā-li-ka',
      'فِى': 'fī',
      'كَانَ': 'kā-na',
      'ثُمَّ': 'thu-mma',
      'عَلَىٰ': 'ʿa-lā',
      'لَا': 'lā',
      'هُوَ': 'hu-wa',
      'أَوْ': 'ʾaw',
      'وَمَا': 'wa-mā',
      'قُلْ': 'qul',
      'كِتَٰبًا': 'ki-tā-ban',
    };
    cases.forEach((w, lat) {
      final u = segmentWord(w);
      expect(u, isNotNull, reason: w);
      expect(joinLat(u!), lat, reason: w);
    });
  });

  test('unsupported words return null', () {
    expect(segmentWord('ٱللَّهِ'), isNull);
    expect(segmentWord('بِهِۦ'), isNull);
  });

  test('frequency list stats', () {
    final d = jsonDecode(
      File('assets/data/words.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final words = (d['words'] as List).cast<List>();
    var clean = 0;
    for (final w in words) {
      if (segmentWord(w[0] as String) != null) clean++;
    }
    // ignore: avoid_print
    print('clean $clean of ${words.length}');
    expect(clean, greaterThan(300));
  });

  test('noon rules cover all 28 letters', () {
    final all = noonRuleLetters.values.join();
    expect(all.length, 28);
  });
}
