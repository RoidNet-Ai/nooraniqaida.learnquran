import 'dart:convert';

import 'package:flutter/services.dart';

import 'surah_meta.dart';

class QuranWord {
  const QuranWord(this.text, this.count, this.surah, this.ayah, this.rank);
  final String text;
  final int count;
  final int surah;
  final int ayah;
  final int rank;
}

class VocabEntry {
  const VocabEntry(this.word, this.gloss);
  final QuranWord word;
  final Map<String, String> gloss;
  String meaning(String lang) => gloss[lang] ?? gloss['en'] ?? '';
}

/// Quran text from the verbatim Tanzil file (assets/data/quran_uthmani.txt,
/// CC BY 3.0, unmodified, copyright notice kept in the file), the frequency
/// list counted from that text, and the curated word meanings.
class QuranRepo {
  QuranRepo._();
  static final QuranRepo instance = QuranRepo._();

  late final Map<int, List<String>> _ayahs;
  late final List<QuranWord> frequent;
  late final int totalTokens;
  late final int coveredTokens;
  late final List<VocabEntry> vocab;
  bool _loaded = false;

  static const int bismillahWords = 4;

  /// Index of the first ayah of each surah in the 1..6236 numbering.
  static final List<int> _offset = () {
    final o = <int>[];
    var n = 0;
    for (final s in surahMeta) {
      o.add(n);
      n += s.ayahCount;
    }
    return o;
  }();

  static int globalAyah(int surah, int ayah) => _offset[surah - 1] + ayah;

  Future<void> load([AssetBundle? bundle]) async {
    if (_loaded) return;
    final b = bundle ?? rootBundle;
    final raw = await b.loadString('assets/data/quran_uthmani.txt');
    final map = <int, List<String>>{};
    for (final line in const LineSplitter().convert(raw)) {
      if (line.isEmpty || line.startsWith('#')) continue;
      final p = line.split('|');
      if (p.length < 3) continue;
      (map[int.parse(p[0])] ??= []).add(p.sublist(2).join('|'));
    }
    _ayahs = map;
    final words = jsonDecode(
      await b.loadString('assets/data/words.json'),
    ) as Map<String, dynamic>;
    totalTokens = words['total_tokens'] as int;
    coveredTokens = words['covered'] as int;
    final list = (words['words'] as List).cast<List>();
    frequent = [
      for (var i = 0; i < list.length; i++)
        QuranWord(
          list[i][0] as String,
          list[i][1] as int,
          list[i][2] as int,
          list[i][3] as int,
          i + 1,
        ),
    ];
    final v = jsonDecode(await b.loadString('assets/data/vocab.json')) as List;
    vocab = [
      for (final e in v.cast<Map<String, dynamic>>())
        VocabEntry(
          QuranWord(
            e['w'] as String,
            e['n'] as int,
            e['s'] as int,
            e['a'] as int,
            e['r'] as int,
          ),
          (e['g'] as Map<String, dynamic>).cast<String, String>(),
        ),
    ];
    _loaded = true;
  }

  /// Ayah text exactly as in the Tanzil file, minus the bismillah that the
  /// file prefixes to ayah 1 of most surahs (the app shows it as a header).
  String ayah(int surah, int number) {
    final text = _ayahs[surah]![number - 1];
    if (number == 1 && surah != 1 && surah != 9) {
      return text.split(' ').skip(bismillahWords).join(' ');
    }
    return text;
  }

  String get bismillah => _ayahs[1]![0];

  int ayahCount(int surah) => _ayahs[surah]!.length;

  /// Test hook: sum of all ayahs.
  int get totalAyahs => _ayahs.values.fold(0, (a, l) => a + l.length);
}
