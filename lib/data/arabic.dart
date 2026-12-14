/// Arabic letter data and a small reading engine: splits a vocalised word into
/// syllable units with a simple Latin reading. Only plain, fully vocalised
/// words are supported; anything else returns null so the app never shows a
/// guessed reading.
library;

class Letter {
  const Letter(
    this.id,
    this.ch,
    this.nameLat,
    this.nameAr,
    this.sound, {
    this.joinsLeft = true,
    this.hint = false,
  });

  final String id;
  final String ch;
  final String nameLat;
  final String nameAr;

  /// Latin sound of the letter as a consonant.
  final String sound;

  /// False for the six letters that never join to the letter after them.
  final bool joinsLeft;

  /// True when a written hint exists for learners (`hint_<id>` string).
  final bool hint;

  static const String zwj = '\u200D';

  String get isolated => ch;
  String get initial => joinsLeft ? '$ch$zwj' : ch;
  String get medial => joinsLeft ? '$zwj$ch$zwj' : '$zwj$ch';
  String get finalForm => '$zwj$ch';

  /// Letter name with full vowel marks, for lesson audio.
  String get nameArVocalised => _vocalisedNames[id] ?? nameAr;

  /// The letter as a syllable carrier (alif is written as hamza on alif).
  String carrier(String vowelMark) {
    if (id == 'alif') return vowelMark == kasra ? 'إ$vowelMark' : 'أ$vowelMark';
    return '$ch$vowelMark';
  }

  String get carrierSound => id == 'alif' ? 'ʾ' : sound;
}

const String fatha = '\u064E';
const String damma = '\u064F';
const String kasra = '\u0650';
const String shadda = '\u0651';
const String sukun = '\u0652';
const String fathatan = '\u064B';
const String dammatan = '\u064C';
const String kasratan = '\u064D';
const String dagger = '\u0670';

const List<Letter> letters = [
  Letter('alif', 'ا', 'Alif', 'ألف', 'ā', joinsLeft: false, hint: true),
  Letter('baa', 'ب', 'Baa', 'باء', 'b'),
  Letter('taa', 'ت', 'Taa', 'تاء', 't'),
  Letter('thaa', 'ث', 'Thaa', 'ثاء', 'th', hint: true),
  Letter('jeem', 'ج', 'Jeem', 'جيم', 'j', hint: true),
  Letter('haa', 'ح', 'Ḥaa', 'حاء', 'ḥ', hint: true),
  Letter('khaa', 'خ', 'Khaa', 'خاء', 'kh', hint: true),
  Letter('daal', 'د', 'Daal', 'دال', 'd', joinsLeft: false),
  Letter('dhaal', 'ذ', 'Dhaal', 'ذال', 'dh', joinsLeft: false, hint: true),
  Letter('raa', 'ر', 'Raa', 'راء', 'r', joinsLeft: false, hint: true),
  Letter('zaay', 'ز', 'Zaay', 'زاي', 'z', joinsLeft: false),
  Letter('seen', 'س', 'Seen', 'سين', 's'),
  Letter('sheen', 'ش', 'Sheen', 'شين', 'sh'),
  Letter('saad', 'ص', 'Ṣaad', 'صاد', 'ṣ', hint: true),
  Letter('daad', 'ض', 'Ḍaad', 'ضاد', 'ḍ', hint: true),
  Letter('taa2', 'ط', 'Ṭaa', 'طاء', 'ṭ', hint: true),
  Letter('zaa2', 'ظ', 'Ẓaa', 'ظاء', 'ẓ', hint: true),
  Letter('ayn', 'ع', 'ʿAyn', 'عين', 'ʿ', hint: true),
  Letter('ghayn', 'غ', 'Ghayn', 'غين', 'gh', hint: true),
  Letter('faa', 'ف', 'Faa', 'فاء', 'f'),
  Letter('qaaf', 'ق', 'Qaaf', 'قاف', 'q', hint: true),
  Letter('kaaf', 'ك', 'Kaaf', 'كاف', 'k'),
  Letter('laam', 'ل', 'Laam', 'لام', 'l'),
  Letter('meem', 'م', 'Meem', 'ميم', 'm'),
  Letter('noon', 'ن', 'Noon', 'نون', 'n'),
  Letter('haa2', 'ه', 'Haa', 'هاء', 'h'),
  Letter('waw', 'و', 'Waw', 'واو', 'w', joinsLeft: false),
  Letter('yaa', 'ي', 'Yaa', 'ياء', 'y'),
];

Letter letterById(String id) => letters.firstWhere((l) => l.id == id);

/// Noon sakinah and tanween rules, by the letter that follows.
enum NoonRule { idhhar, idgham, iqlab, ikhfa }

const Map<NoonRule, String> noonRuleLetters = {
  NoonRule.idhhar: 'ءهعحغخ',
  NoonRule.idgham: 'يرملون',
  NoonRule.iqlab: 'ب',
  NoonRule.ikhfa: 'تثجدذزسشصضطظفقك',
};

NoonRule noonRuleFor(String ch) =>
    noonRuleLetters.entries.firstWhere((e) => e.value.contains(ch)).key;

/// Meem sakinah rules.
enum MeemRule { ikhfa, idgham, idhhar }

MeemRule meemRuleFor(String ch) => ch == 'ب'
    ? MeemRule.ikhfa
    : ch == 'م'
    ? MeemRule.idgham
    : MeemRule.idhhar;

/// Letters after "al": the lam is silent (assimilated) before sun letters.
const String sunLetters = 'تثدذرزسشصضطظلن';
const String moonLetters = 'ابجحخعغفقكمهوي';

bool isSunLetter(String ch) => sunLetters.contains(ch);

class Unit {
  const Unit(this.text, this.lat);
  final String text;
  final String lat;
}

const _vowelLat = {fatha: 'a', kasra: 'i', damma: 'u'};
const _longLat = {'a': 'ā', 'i': 'ī', 'u': 'ū'};

String _consonant(String ch) {
  switch (ch) {
    case 'ء' || 'أ' || 'إ' || 'ؤ' || 'ئ':
      return 'ʾ';
    case 'ة':
      return 't';
    case 'ى':
      return 'y';
  }
  for (final l in letters) {
    if (l.ch == ch) return l.sound == 'ā' ? 'ʾ' : l.sound;
  }
  return '';
}

bool _isMark(int c) =>
    (c >= 0x064B && c <= 0x0652) || c == 0x0670 || c == 0x0654 || c == 0x0653;

bool _isBase(int c) =>
    'ءأؤإئابةتثجحخدذرزسشصضطظعغفقكلمنهويى'.contains(String.fromCharCode(c));

class _Cluster {
  _Cluster(this.base);
  final String base;
  final List<String> marks = [];
  bool has(String m) => marks.contains(m);
  String get text => base + marks.join();
}

class _U {
  String cons = '';
  String vowel = '';
  String closeCons = '';
  bool long = false;
  bool closed = false;
  bool tanween = false;
  String text = '';
  String get lat {
    final v = long ? _longLat[vowel]! : vowel;
    return '$cons$v${tanween ? 'n' : ''}$closeCons';
  }
}

/// Splits a word into units with a Latin reading, or null when the word has
/// anything this engine does not handle (alif wasla, small high marks,
/// maddah, tatweel, initial bare vowel letters).
List<Unit>? segmentWord(String word) {
  final clusters = <_Cluster>[];
  for (final r in word.runes) {
    if (_isBase(r)) {
      clusters.add(_Cluster(String.fromCharCode(r)));
    } else if (_isMark(r)) {
      if (r == 0x0653 || clusters.isEmpty) return null;
      clusters.last.marks.add(String.fromCharCode(r));
    } else {
      return null;
    }
  }
  if (clusters.isEmpty) return null;

  // A shadda on the first letter only marks assimilation with the word before
  // it, so the word alone has no honest reading.
  if (clusters.first.has(shadda)) return null;

  final units = <_U>[];
  for (var i = 0; i < clusters.length; i++) {
    final c = clusters[i];
    final vowels = [fatha, kasra, damma].where(c.has).toList();
    final tanweens = [fathatan, kasratan, dammatan].where(c.has).toList();
    final bare = vowels.isEmpty && tanweens.isEmpty && !c.has(sukun);

    // Silent alif after fathatan.
    if ((c.base == 'ا' || c.base == 'ى') &&
        bare &&
        units.isNotEmpty &&
        units.last.tanween) {
      units.last.text += c.text;
      continue;
    }
    // Dagger alif on alif maksura: lengthens the previous fatha.
    if (c.has(dagger) && (c.base == 'ى' || c.base == 'ا')) {
      if (units.isEmpty) return null;
      final p = units.last;
      if (p.vowel != 'a' || p.long || p.closed) return null;
      p.long = true;
      p.text += c.text;
      continue;
    }
    // Long vowel carried by a bare alif, waw, yaa or alif maksura.
    if ('اويى'.contains(c.base) && bare && units.isNotEmpty) {
      final p = units.last;
      final v = p.vowel;
      final ok =
          (v == 'a' && (c.base == 'ا' || c.base == 'ى')) ||
          (v == 'i' && (c.base == 'ي' || c.base == 'ى')) ||
          (v == 'u' && c.base == 'و');
      if (ok && !p.long && !p.closed && !p.tanween) {
        p.long = true;
        p.text += c.text;
        continue;
      }
    }
    // Sukoon (and leen): the consonant closes the previous unit. A final
    // letter with no mark is read as silent-vowel (the text omits the sukoon).
    if (c.has(sukun) ||
        (bare && i == clusters.length - 1 && units.isNotEmpty)) {
      if (units.isEmpty) return null;
      final p = units.last;
      if (p.closed || c.has(shadda)) return null;
      final leen =
          (c.base == 'و' || c.base == 'ي') && p.vowel == 'a' && !p.long;
      p.closeCons = leen ? (c.base == 'و' ? 'w' : 'y') : _consonant(c.base);
      if (p.closeCons.isEmpty) return null;
      p.closed = true;
      p.text += c.text;
      continue;
    }
    // A new consonant unit with a vowel.
    final cons = _consonant(c.base);
    if (cons.isEmpty) return null;
    final u = _U();
    u.cons = c.has(shadda) ? '$cons$cons' : cons;
    if (tanweens.isNotEmpty) {
      u.tanween = true;
      u.vowel = tanweens.first == fathatan
          ? 'a'
          : tanweens.first == kasratan
          ? 'i'
          : 'u';
    } else if (vowels.isNotEmpty) {
      u.vowel = _vowelLat[vowels.first]!;
      if (c.has(dagger)) {
        if (u.vowel != 'a') return null;
        u.long = true;
      }
    } else if (c.has(dagger)) {
      u.vowel = 'a';
      u.long = true;
    } else {
      return null;
    }
    u.text = c.text;
    units.add(u);
  }
  return [for (final u in units) Unit(u.text, u.lat)];
}

String joinLat(List<Unit> u) => u.map((e) => e.lat).join('-');

const Map<String, String> _vocalisedNames = {
  'alif': 'أَلِف',
  'baa': 'بَاء',
  'taa': 'تَاء',
  'thaa': 'ثَاء',
  'jeem': 'جِيم',
  'haa': 'حَاء',
  'khaa': 'خَاء',
  'daal': 'دَال',
  'dhaal': 'ذَال',
  'raa': 'رَاء',
  'zaay': 'زَاي',
  'seen': 'سِين',
  'sheen': 'شِين',
  'saad': 'صَاد',
  'daad': 'ضَاد',
  'taa2': 'طَاء',
  'zaa2': 'ظَاء',
  'ayn': 'عَيْن',
  'ghayn': 'غَيْن',
  'faa': 'فَاء',
  'qaaf': 'قَاف',
  'kaaf': 'كَاف',
  'laam': 'لَام',
  'meem': 'مِيم',
  'noon': 'نُون',
  'haa2': 'هَاء',
  'waw': 'وَاو',
  'yaa': 'يَاء',
};
