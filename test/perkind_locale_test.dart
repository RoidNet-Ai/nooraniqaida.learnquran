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
String shown(Choice c, Map<String, String> table) =>
    c.kind == Kind.key ? (table[c.text] ?? c.text) : c.text;

String verdict(
  String label,
  List<Question> qs, [
  Map<String, String> table = enStrings,
]) {
  var uniq = 0, longest = 0, slots = 0;
  for (final q in qs) {
    if (q.choices.length < 3) continue;
    final lens = [for (final c in q.choices) shown(c, table).length];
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

  test('noon rule reads the same in every locale', () async {
    final r = QuranRepo.instance;
    await r.load();
    final rows = <String, List<Question>>{};
    for (final loc in allStrings.keys) {
      rows[loc] = <Question>[];
    }
    for (var seed = 1; seed <= 50; seed++) {
      final rnd = Random(seed);
      for (var n = 1; n <= lessonCount; n++) {
        for (final q in lessonQuestions(n, rnd)) {
          if (q.promptKey != 'qNoonRule') continue;
          for (final loc in rows.keys) {
            rows[loc]!.add(q);
          }
        }
      }
    }
    // The four options are the rule names in each locale's own convention, so
    // the cue is settled by the spelling rather than by a tuned gloss. Where the
    // four names are not the same length the longest one is still shared, and
    // where it is not (fr and id spell Idgham as the only six-character name) the
    // band below decides whether that spelling carries a cue at all.
    final bad = <String>[];
    for (final e in rows.entries) {
      final line = verdict('qNoonRule[${e.key}]', e.value, allStrings[e.key]!);
      // ignore: avoid_print
      print(line);
      if (line.startsWith('RED')) bad.add(line);
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('every prompt kind holds the band over 50 draws', () async {
    final r = QuranRepo.instance;
    await r.load();
    final byKind = <String, List<Question>>{};
    for (var seed = 1; seed <= 50; seed++) {
      final rnd = Random(seed);
      for (var n = 1; n <= lessonCount; n++) {
        for (final q in lessonQuestions(n, rnd)) {
          (byKind['lesson:${q.promptKey}'] ??= []).add(q);
        }
      }
      for (final l in supportedLangCodes) {
        for (final q in vocabQuestions(r.vocab, l, rnd)) {
          (byKind['vocab:$l:${q.promptKey}'] ??= []).add(q);
        }
      }
      for (final s in [1, 2, 36, 67, 78, 112]) {
        for (final q in surahWordQuestions(s, rnd)) {
          (byKind['surah:${q.promptKey}'] ??= []).add(q);
        }
      }
    }
    final reds = <String>[];
    for (final e in byKind.entries) {
      final line = verdict(e.key, e.value);
      // ignore: avoid_print
      print(line);
      if (line.startsWith('RED')) reds.add(line);
    }
    expect(reds, isEmpty, reason: reds.join('\n'));
  });
}
