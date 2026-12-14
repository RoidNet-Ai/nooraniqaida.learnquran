import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:noorani_qaida/core/l10n/strings.dart';
import 'package:noorani_qaida/core/l10n/strings_en.dart';
import 'package:noorani_qaida/data/curriculum.dart';
import 'package:noorani_qaida/data/quiz.dart';
import 'package:noorani_qaida/data/quran_repo.dart';

/// This app has no authored bank: the quiz is drawn at runtime, so a length cue
/// cannot be measured once and filed. It is measured the way the app makes it -
/// one draw per seed, through the same calls the pages make - and every draw is
/// held to the fleet band.
///
/// Chance is (rows where one option is strictly the longest / rows) / options.
/// A draw is red when the key is the unique longest more often than
/// max(1.5 x chance, chance + 3 standard errors), or, when ties are rare, less
/// often than min(0.5 x chance, chance - 3 standard errors). A draw too small to
/// judge says so instead of passing.
String shown(Choice c) =>
    c.kind == Kind.key ? (enStrings[c.text] ?? c.text) : c.text;

String verdict(String label, List<Question> qs) {
  var uniq = 0, longest = 0, slots = 0;
  for (final q in qs) {
    if (q.choices.length < 3) continue;
    final lens = [for (final c in q.choices) shown(c).length];
    final mx = lens.reduce((a, b) => a > b ? a : b);
    if (lens.where((l) => l == mx).length != 1) continue;
    uniq++;
    slots = q.choices.length;
    if (lens[q.answer] == mx) longest++;
  }
  final n = qs.length;
  if (uniq == 0) return 'NO-CUE $label: nothing to measure';
  final chance = (uniq / n) / slots;
  final sd = sqrt(chance * (1 - chance) / n);
  final ceiling = max(1.5 * chance, chance + 3 * sd);
  final floor = min(0.5 * chance, chance - 3 * sd);
  final obs = longest / n;
  final line =
      '$label n=$n chance=${(chance * 100).toStringAsFixed(1)}% '
      'ceiling=${(ceiling * 100).toStringAsFixed(1)}% '
      'observed=${(obs * 100).toStringAsFixed(1)}% = '
      '${(obs / chance).toStringAsFixed(2)}x chance';
  if (uniq < 30) return 'SMALL $line, only $uniq unique-maximum rows';
  if (obs > ceiling) return 'RED $line';
  if (uniq / n >= 0.5 && obs < floor) return 'RED-FLOOR $line';
  return 'PASS $line';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every runtime draw holds the length band', () async {
    final r = QuranRepo.instance;
    await r.load();
    final reds = <String>[];
    for (var seed = 1; seed <= 50; seed++) {
      final rnd = Random(seed);
      final qs = <Question>[];
      for (var n = 1; n <= lessonCount; n++) {
        qs.addAll(lessonQuestions(n, rnd));
      }
      for (final l in supportedLangCodes) {
        qs.addAll(vocabQuestions(r.vocab, l, rnd));
      }
      for (final s in [1, 2, 36, 67, 78, 112]) {
        qs.addAll(surahWordQuestions(s, rnd));
      }
      final line = verdict('seed $seed', qs);
      // ignore: avoid_print
      print(line);
      if (line.startsWith('RED')) reds.add(line);
    }
    expect(reds, isEmpty, reason: reds.join('\n'));
  });
}
