import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:noorani_qaida/core/l10n/strings.dart';
import 'package:noorani_qaida/data/curriculum.dart';
import 'package:noorani_qaida/data/quiz.dart';
import 'package:noorani_qaida/data/quran_repo.dart';

/// Guards where the correct choice lands inside its own option list.
///
/// quiz.dart shuffles the options with the same Random it draws the question
/// from, so the position is uniform by construction - until someone changes
/// the generator and it silently is not. quiz_bias_test.dart holds the length
/// cue over the same seeded draws; this holds the position, grouped by how many
/// options the question has, because a 3-option and a 4-option question do not
/// share a chance level.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('correct answers land in every slot over seeded draws', () async {
    final r = QuranRepo.instance;
    await r.load();
    final rnd = Random(7);
    final byKind = <String, List<int>>{};

    void collect(String kind, Question q) {
      if (q.choices.length < 3) return;
      (byKind['$kind/${q.choices.length}'] ??= <int>[]).add(q.answer);
    }

    for (var rep = 0; rep < 40; rep++) {
      for (var n = 1; n <= lessonCount; n++) {
        for (final q in lessonQuestions(n, rnd)) {
          collect('lesson:${q.promptKey}', q);
        }
      }
      for (final l in supportedLangCodes) {
        for (final q in vocabQuestions(r.vocab, l, rnd)) {
          collect('vocab:$l:${q.promptKey}', q);
        }
      }
      for (final s in [1, 2, 36, 67, 78, 112]) {
        for (final q in surahWordQuestions(s, rnd)) {
          collect('surah:${q.promptKey}', q);
        }
      }
    }

    var measured = 0;
    for (final e in byKind.entries) {
      if (e.value.length < 30) continue;
      measured++;
      final slots = int.parse(e.key.split('/').last);
      final counts = List<int>.filled(slots, 0);
      for (final a in e.value) {
        counts[a]++;
      }
      final expected = e.value.length / slots;
      for (var s = 0; s < slots; s++) {
        expect(
          counts[s],
          greaterThanOrEqualTo(expected * 0.5),
          reason: '${e.key} slot $s is starved: $counts',
        );
        expect(
          counts[s],
          lessThanOrEqualTo(expected * 1.5),
          reason: '${e.key} slot $s is overloaded: $counts',
        );
      }
    }
    expect(
      measured,
      greaterThan(0),
      reason: 'no question kind had enough draws to measure',
    );
  });
}
