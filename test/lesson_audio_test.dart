import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:noorani_qaida/data/curriculum.dart';
import 'package:noorani_qaida/data/quran_repo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async => QuranRepo.instance.load());
  test('every lesson item and rule example has bundled audio', () {
    final manifest = jsonDecode(
      File('assets/audio/lessons/manifest.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    var checked = 0;
    void check(DrillItem item, String where) {
      expect(item.spoken, isNotEmpty, reason: where);
      final asset = lessonAudioAsset(item.spoken);
      expect(manifest[item.spoken], asset.split('/').last, reason: where);
      final file = File(asset);
      expect(file.existsSync(), true, reason: '$where ${item.spoken}');
      expect(file.lengthSync(), greaterThan(1000), reason: where);
      checked++;
    }

    for (var n = 1; n <= lessonCount; n++) {
      final items = lessonItems(n);
      if (n <= 13 || n >= 17) {
        expect(items, isNotEmpty, reason: 'lesson $n items');
      }
      for (final i in items) {
        check(i, 'lesson $n');
      }
      for (final c in ruleCards(n)) {
        expect(c.examples, isNotEmpty, reason: 'lesson $n ${c.titleKey}');
        for (final e in c.examples) {
          check(e, 'lesson $n example');
        }
      }
    }
    expect(checked, greaterThan(1000));
  });

  test('rule quizzes cover every rule without repeats', () {
    for (final n in [14, 15, 16]) {
      final qs = lessonQuestions(n, Random(7));
      expect(qs.length, 10);
      final answers = qs.map((q) => q.choices[q.answer].text).toSet();
      expect(
        answers.length,
        n == 16
            ? 2
            : n == 15
            ? 3
            : 4,
        reason: 'L$n',
      );
    }
  });
}
