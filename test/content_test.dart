import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:noorani_qaida/core/l10n/strings.dart';
import 'package:noorani_qaida/data/arabic.dart';
import 'package:noorani_qaida/data/curriculum.dart';
import 'package:noorani_qaida/data/quran_repo.dart';
import 'package:noorani_qaida/data/surah_meta.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('l10n', () {
    test('all 9 languages have identical keys', () {
      final en = allStrings['en']!.keys.toSet();
      expect(allStrings.length, 9);
      for (final e in allStrings.entries) {
        expect(e.value.keys.toSet(), en, reason: e.key);
      }
    });

    test('placeholders match English in every language', () {
      final re = RegExp(r'\{[a-z]+\}');
      for (final e in allStrings['en']!.entries) {
        final want = re.allMatches(e.value).map((m) => m.group(0)).toSet();
        for (final l in allStrings.entries) {
          final got = re
              .allMatches(l.value[e.key]!)
              .map((m) => m.group(0))
              .toSet();
          expect(got, want, reason: '${l.key}:${e.key}');
        }
      }
    });

    test('every t(...) key used in lib exists', () {
      final en = allStrings['en']!;
      final re = RegExp(r"context\.t\('([A-Za-z0-9_]+)'");
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        if (f.path.contains('l10n')) continue;
        for (final m in re.allMatches(f.readAsStringSync())) {
          expect(
            en.containsKey(m.group(1)),
            true,
            reason: '${f.path} ${m.group(1)}',
          );
        }
      }
    });

    test('lesson, rule and letter-hint keys exist', () {
      final en = allStrings['en']!;
      for (var n = 1; n <= lessonCount; n++) {
        expect(en.containsKey('lesson${n}Title'), true);
        expect(en.containsKey('lesson${n}Note'), true);
        for (final c in ruleCards(n)) {
          expect(en.containsKey(c.titleKey), true, reason: c.titleKey);
          expect(en.containsKey(c.bodyKey), true, reason: c.bodyKey);
        }
      }
      for (final l in letters.where((l) => l.hint)) {
        expect(en.containsKey('hint_${l.id}'), true, reason: l.id);
      }
    });
  });

  group('data', () {
    test('28 letters and 34 lessons', () {
      expect(letters.length, 28);
      expect(lessons.length, 34);
      expect(lessonCount, 34);
    });

    test('segmenter reads simple vowelled words', () {
      final u = segmentWord('بِسْمِ');
      expect(u, isNotNull);
      expect(joinLat(u!), 'bis-mi');
    });

    test('Quran text loads, 6236 ayahs, counts match metadata', () async {
      final r = QuranRepo.instance;
      await r.load();
      expect(r.totalAyahs, 6236);
      for (final s in surahMeta) {
        expect(r.ayahCount(s.number), s.ayahCount, reason: '${s.number}');
      }
      expect(r.ayah(112, 1).startsWith('قُلْ'), true);
      expect(surahMeta.length, 114);
      expect(QuranRepo.globalAyah(114, 6), 6236);
    });

    test('word list and vocab load, vocab covers 8 languages', () async {
      final r = QuranRepo.instance;
      await r.load();
      expect(r.frequent.length, 1500);
      expect(r.vocab.isNotEmpty, true);
      for (final v in r.vocab) {
        for (final l in supportedLangCodes) {
          expect(
            v.gloss[l]?.isNotEmpty ?? false,
            true,
            reason: '${v.word.text} $l',
          );
        }
      }
    });

    test('every lesson builds valid questions', () async {
      final r = QuranRepo.instance;
      await r.load();
      final rnd = Random(1);
      for (var n = 1; n <= lessonCount; n++) {
        final qs = lessonQuestions(n, rnd);
        expect(qs.isNotEmpty, true, reason: 'lesson $n');
        for (final q in qs) {
          expect(q.answer, inInclusiveRange(0, q.choices.length - 1));
          final texts = q.choices.map((c) => c.text).toSet();
          expect(texts.length, q.choices.length, reason: 'dupes in ${q.id}');
        }
      }
      expect(
        wordReadingQuestions(r.frequent.take(100).toList(), rnd),
        isNotEmpty,
      );
      expect(vocabQuestions(r.vocab, 'en', rnd), isNotEmpty);
    });
  });
}
