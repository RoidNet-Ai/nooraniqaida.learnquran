import 'dart:math';

import 'arabic.dart';
import 'quiz.dart';
import 'quran_repo.dart';

/// One thing to read in a lesson: Arabic, its Latin reading, and an optional
/// label (for example the letter name).
class DrillItem {
  const DrillItem(this.arabic, this.lat, {this.label = ''});
  final String arabic;
  final String lat;
  final String label;
}

enum LessonKind { letters, drill, rules }

/// A card on a rules lesson: a title and body string key, plus Arabic letters.
class RuleCard {
  const RuleCard(this.titleKey, this.bodyKey, this.letters);
  final String titleKey;
  final String bodyKey;
  final String letters;
}

class Lesson {
  const Lesson(this.n, this.kind);
  final int n;
  final LessonKind kind;
  String get titleKey => 'lesson${n}Title';
  String get noteKey => 'lesson${n}Note';
}

const int lessonCount = 17;

const List<Lesson> lessons = [
  Lesson(1, LessonKind.letters),
  Lesson(2, LessonKind.letters),
  Lesson(3, LessonKind.drill),
  Lesson(4, LessonKind.drill),
  Lesson(5, LessonKind.drill),
  Lesson(6, LessonKind.drill),
  Lesson(7, LessonKind.drill),
  Lesson(8, LessonKind.drill),
  Lesson(9, LessonKind.drill),
  Lesson(10, LessonKind.drill),
  Lesson(11, LessonKind.drill),
  Lesson(12, LessonKind.drill),
  Lesson(13, LessonKind.drill),
  Lesson(14, LessonKind.rules),
  Lesson(15, LessonKind.rules),
  Lesson(16, LessonKind.rules),
  Lesson(17, LessonKind.drill),
];

/// Letters that can carry any vowel and close a syllable cleanly (no alif,
/// waw or yaa, which act as long vowels or leen in the later lessons).
final List<Letter> _consonants = letters
    .where((l) => !{'alif', 'waw', 'yaa'}.contains(l.id))
    .toList();

const _vowels = [fatha, kasra, damma];
const _vowelLat = {fatha: 'a', kasra: 'i', damma: 'u'};

List<DrillItem> _syllables(String vowel) => [
  for (final l in letters)
    DrillItem(
      l.carrier(vowel),
      '${l.carrierSound}${_vowelLat[vowel]}',
      label: l.nameLat,
    ),
];

List<DrillItem> lessonItems(int n) {
  switch (n) {
    case 1:
      return [
        for (final l in letters)
          DrillItem(l.ch, l.sound == 'ā' ? 'ā' : l.sound, label: l.nameLat),
      ];
    case 2:
      return [
        for (final l in letters)
          DrillItem(
            '${l.initial}${l.medial}${l.finalForm}',
            l.nameLat,
            label: l.nameLat,
          ),
      ];
    case 3:
      return _syllables(fatha);
    case 4:
      return _syllables(kasra);
    case 5:
      return _syllables(damma);
    case 6:
      return [
        for (final l in letters)
          for (final v in _vowels)
            DrillItem(l.carrier(v), '${l.carrierSound}${_vowelLat[v]}'),
      ];
    case 7:
      const tw = {fathatan: 'an', kasratan: 'in', dammatan: 'un'};
      return [
        for (final l in letters)
          for (final e in tw.entries)
            DrillItem(
              l.id == 'alif' ? 'أ${e.key}' : '${l.ch}${e.key}',
              '${l.carrierSound}${e.value}',
            ),
      ];
    case 8:
      return [
        for (final l in letters.where((l) => l.id != 'alif'))
          DrillItem('${l.ch}$dagger', '${l.sound}ā', label: l.nameLat),
      ];
    case 9:
      return [
        for (final l in letters.where((l) => l.id != 'alif'))
          for (final p in [
            (fatha, 'ا', 'ā'),
            (kasra, 'ي', 'ī'),
            (damma, 'و', 'ū'),
          ])
            DrillItem('${l.ch}${p.$1}${p.$2}', '${l.sound}${p.$3}'),
      ];
    case 10:
      return [
        for (final l in letters.where((l) => l.id != 'alif'))
          for (final p in [('و', 'aw'), ('ي', 'ay')])
            DrillItem('${l.ch}$fatha${p.$1}$sukun', '${l.sound}${p.$2}'),
      ];
    case 11:
      return [
        for (final v in _vowels)
          for (var k = 0; k < 14; k++)
            DrillItem(
              '${_consonants[(k * 2 + 1) % _consonants.length].ch}$v'
                  '${_consonants[(k * 5 + 3) % _consonants.length].ch}$sukun',
              '${_consonants[(k * 2 + 1) % _consonants.length].sound}'
                  '${_vowelLat[v]}'
                  '${_consonants[(k * 5 + 3) % _consonants.length].sound}',
            ),
      ];
    case 12:
      return [
        for (final l in _consonants)
          for (final v in _vowels)
            DrillItem(
              '${l.ch}$shadda$v',
              '${l.sound}${l.sound}${_vowelLat[v]}',
            ),
      ];
    case 13:
      return _readableWords(60);
    default:
      return const [];
  }
}

/// The first [n] frequent words with a clean reading, shorter ones first
/// within the top 400.
List<DrillItem> _readableWords(int n) {
  final out = <DrillItem>[];
  for (final w in QuranRepo.instance.frequent.take(400)) {
    final u = segmentWord(w.text);
    if (u == null || u.length > 4) continue;
    out.add(DrillItem(w.text, joinLat(u)));
    if (out.length == n) break;
  }
  return out;
}

List<RuleCard> ruleCards(int n) {
  switch (n) {
    case 14:
      return [
        RuleCard(
          'ruleIdhharCard',
          'ruleIdhharBody',
          noonRuleLetters[NoonRule.idhhar]!,
        ),
        RuleCard(
          'ruleIdghamCard',
          'ruleIdghamBody',
          noonRuleLetters[NoonRule.idgham]!,
        ),
        RuleCard(
          'ruleIqlabCard',
          'ruleIqlabBody',
          noonRuleLetters[NoonRule.iqlab]!,
        ),
        RuleCard(
          'ruleIkhfaCard',
          'ruleIkhfaBody',
          noonRuleLetters[NoonRule.ikhfa]!,
        ),
      ];
    case 15:
      return const [
        RuleCard('ruleMeemIkhfa', 'ruleMeemIkhfaBody', 'ب'),
        RuleCard('ruleMeemIdgham', 'ruleMeemIdghamBody', 'م'),
        RuleCard('ruleMeemIdhhar', 'ruleMeemIdhharBody', ''),
      ];
    case 16:
      return const [
        RuleCard('ruleSun', 'ruleSunBody', sunLetters),
        RuleCard('ruleMoon', 'ruleMoonBody', moonLetters),
      ];
  }
  return const [];
}

/// Questions for a lesson, built fresh (and shuffled) on each call.
List<Question> lessonQuestions(int n, Random rnd, {int count = 10}) {
  if (n == 17) {
    final all = <Question>[];
    for (final k in [3, 4, 5, 7, 9, 10, 11, 12, 13, 14, 15, 16]) {
      all.addAll(lessonQuestions(k, rnd, count: 2));
    }
    all.shuffle(rnd);
    return all.take(count).toList();
  }
  final lesson = lessons[n - 1];
  switch (lesson.kind) {
    case LessonKind.letters:
      return _letterQuestions(n, rnd, count);
    case LessonKind.drill:
      final items = lessonItems(n);
      final pool = [for (final i in items) Choice(i.lat, Kind.latin)];
      final picks = ([...items]..shuffle(rnd)).take(count);
      return [
        for (final i in picks)
          mcq(
            id: 'L$n:${i.arabic}',
            promptKey: 'qSound',
            prompt: i.arabic,
            promptKind: Kind.arabic,
            correct: Choice(i.lat, Kind.latin),
            pool: pool,
            rnd: rnd,
          ),
      ];
    case LessonKind.rules:
      return _ruleQuestions(n, rnd, count);
  }
}

List<Question> _letterQuestions(int n, Random rnd, int count) {
  final namePool = [for (final l in letters) Choice(l.nameLat, Kind.latin)];
  final chPool = [for (final l in letters) Choice(l.ch, Kind.arabic)];
  final picks = ([...letters]..shuffle(rnd)).take(count).toList();
  final out = <Question>[];
  for (var i = 0; i < picks.length; i++) {
    final l = picks[i];
    if (n == 1 && i.isOdd) {
      out.add(
        mcq(
          id: 'L1:w:${l.id}',
          promptKey: 'qWhichLetter',
          prompt: l.nameLat,
          promptKind: Kind.latin,
          correct: Choice(l.ch, Kind.arabic),
          pool: chPool,
          rnd: rnd,
        ),
      );
    } else {
      out.add(
        mcq(
          id: 'L$n:${l.id}',
          promptKey: 'qLetterName',
          prompt: n == 2 ? l.medial : l.ch,
          promptKind: Kind.arabic,
          correct: Choice(l.nameLat, Kind.latin),
          pool: namePool,
          rnd: rnd,
        ),
      );
    }
  }
  return out;
}

List<Question> _ruleQuestions(int n, Random rnd, int count) {
  final out = <Question>[];
  for (var i = 0; i < count; i++) {
    switch (n) {
      case 14:
        final l = letters[rnd.nextInt(letters.length)];
        final ch = l.id == 'alif' ? 'ء' : l.ch;
        final rule = noonRuleFor(ch);
        out.add(
          mcq(
            id: 'L14:$ch',
            promptKey: 'qNoonRule',
            prompt: ch,
            promptKind: Kind.arabic,
            correct: Choice('rule${_cap(rule.name)}', Kind.key),
            pool: [
              for (final r in NoonRule.values)
                Choice('rule${_cap(r.name)}', Kind.key),
            ],
            rnd: rnd,
          ),
        );
      case 15:
        final l = letters[rnd.nextInt(letters.length)];
        final ch = l.id == 'alif' ? 'ء' : l.ch;
        final rule = meemRuleFor(ch);
        out.add(
          mcq(
            id: 'L15:$ch',
            promptKey: 'qMeemRule',
            prompt: ch,
            promptKind: Kind.arabic,
            correct: Choice('ruleMeem${_cap(rule.name)}', Kind.key),
            pool: [
              for (final r in MeemRule.values)
                Choice('ruleMeem${_cap(r.name)}', Kind.key),
            ],
            rnd: rnd,
            n: 3,
          ),
        );
      default:
        final l = letters[rnd.nextInt(letters.length)];
        final sun = isSunLetter(l.ch);
        out.add(
          mcq(
            id: 'L16:${l.ch}',
            promptKey: 'qSunMoon',
            prompt: 'ال${l.ch}',
            promptKind: Kind.arabic,
            correct: Choice(sun ? 'ansSilent' : 'ansPronounced', Kind.key),
            pool: const [
              Choice('ansSilent', Kind.key),
              Choice('ansPronounced', Kind.key),
            ],
            rnd: rnd,
            n: 2,
          ),
        );
    }
  }
  return out;
}

String _cap(String s) => s[0].toUpperCase() + s.substring(1);

/// Questions for one letter (used by the alphabet lab).
List<Question> letterQuestions(Letter l, Random rnd) {
  final namePool = [for (final x in letters) Choice(x.nameLat, Kind.latin)];
  final chPool = [for (final x in letters) Choice(x.ch, Kind.arabic)];
  return [
    mcq(
      id: 'A:${l.id}:n',
      promptKey: 'qLetterName',
      prompt: l.ch,
      promptKind: Kind.arabic,
      correct: Choice(l.nameLat, Kind.latin),
      pool: namePool,
      rnd: rnd,
    ),
    mcq(
      id: 'A:${l.id}:c',
      promptKey: 'qWhichLetter',
      prompt: l.nameLat,
      promptKind: Kind.latin,
      correct: Choice(l.ch, Kind.arabic),
      pool: chPool,
      rnd: rnd,
    ),
  ];
}

/// Reading questions for a list of frequent words (clean readings only).
List<Question> wordReadingQuestions(
  List<QuranWord> words,
  Random rnd, {
  int count = 10,
}) {
  final readable = <(QuranWord, String)>[];
  for (final w in words) {
    final u = segmentWord(w.text);
    if (u != null) readable.add((w, joinLat(u)));
  }
  if (readable.length < 3) return const [];
  final pool = [for (final r in readable) Choice(r.$2, Kind.latin)];
  final picks = ([...readable]..shuffle(rnd)).take(count);
  return [
    for (final r in picks)
      mcq(
        id: 'W:${r.$1.text}',
        promptKey: 'qSound',
        prompt: r.$1.text,
        promptKind: Kind.arabic,
        correct: Choice(r.$2, Kind.latin),
        pool: pool,
        rnd: rnd,
      ),
  ];
}

/// Meaning questions over the curated words, in the app language.
List<Question> vocabQuestions(
  List<VocabEntry> entries,
  String lang,
  Random rnd, {
  int count = 10,
}) {
  if (entries.length < 4) return const [];
  final glossPool = [
    for (final e in entries) Choice(e.meaning(lang), Kind.text),
  ];
  final wordPool = [for (final e in entries) Choice(e.word.text, Kind.arabic)];
  final picks = ([...entries]..shuffle(rnd)).take(count).toList();
  return [
    for (var i = 0; i < picks.length; i++)
      i.isEven
          ? mcq(
              id: 'V:${picks[i].word.text}:m',
              promptKey: 'qMeaning',
              prompt: picks[i].word.text,
              promptKind: Kind.arabic,
              correct: Choice(picks[i].meaning(lang), Kind.text),
              pool: glossPool,
              rnd: rnd,
            )
          : mcq(
              id: 'V:${picks[i].word.text}:w',
              promptKey: 'qWhichWord',
              prompt: picks[i].meaning(lang),
              promptKind: Kind.text,
              correct: Choice(picks[i].word.text, Kind.arabic),
              pool: wordPool,
              rnd: rnd,
            ),
  ];
}

/// Reading drill from the words of one surah: only words whose reading can be
/// derived reliably from their vowel marks are used.
List<Question> surahWordQuestions(int surah, Random rnd, {int count = 10}) {
  final repo = QuranRepo.instance;
  final seen = <String>{};
  final readable = <(String, String)>[];
  for (var n = 1; n <= repo.ayahCount(surah); n++) {
    for (final w in repo.ayah(surah, n).split(' ')) {
      if (!seen.add(w)) continue;
      final u = segmentWord(w);
      if (u != null) readable.add((w, joinLat(u)));
    }
  }
  if (readable.length < 4) return const [];
  final pool = [for (final r in readable) Choice(r.$2, Kind.latin)];
  final picks = ([...readable]..shuffle(rnd)).take(count);
  return [
    for (final r in picks)
      mcq(
        id: 'S$surah:${r.$1}',
        promptKey: 'qSound',
        prompt: r.$1,
        promptKind: Kind.arabic,
        correct: Choice(r.$2, Kind.latin),
        pool: pool,
        rnd: rnd,
      ),
  ];
}
