import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:noorani_qaida/core/l10n/strings.dart';
import 'package:noorani_qaida/core/l10n/strings_en.dart';
import 'package:noorani_qaida/data/curriculum.dart';
import 'package:noorani_qaida/data/quiz.dart';
import 'package:noorani_qaida/data/quran_repo.dart';

/// The correct choice must not be the longest one too often, or players can
/// pass by picking the longest answer. Generated over many random draws.
/// Text the player sees: key choices are looked up in the English strings.
String shown(Choice c) =>
    c.kind == Kind.key ? (enStrings[c.text] ?? c.text) : c.text;

double longestShare(List<Question> qs) {
  var longest = 0, counted = 0;
  for (final q in qs) {
    if (q.choices.length < 3) {
      continue; // two-choice questions are 50/50 by nature
    }
    final lens = [for (final c in q.choices) shown(c).length];
    final max = lens.reduce((a, b) => a > b ? a : b);
    if (lens.where((l) => l == max).length != 1) continue; // ties do not count
    counted++;
    if (lens[q.answer] == max) longest++;
  }
  return counted == 0 ? 0 : longest / counted;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('correct answer is the longest choice in at most 45% of quiz questions', () async {
    final r = QuranRepo.instance;
    await r.load();
    final rnd = Random(7);
    final byKind = <String, List<Question>>{};
    for (var rep = 0; rep < 40; rep++) {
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
    for (final e in byKind.entries) {
      if (e.value.length < 30) continue;
      final share = longestShare(e.value);
      // ignore: avoid_print
      print(
        '${e.key}: ${e.value.length} questions, longest-correct ${(share * 100).toStringAsFixed(0)}%',
      );
      expect(share, lessThanOrEqualTo(0.45), reason: e.key);
    }
  });
}
