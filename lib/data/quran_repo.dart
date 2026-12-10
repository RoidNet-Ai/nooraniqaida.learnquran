import 'dart:convert';

import 'package:flutter/services.dart';

import 'riwayat.dart';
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

/// One item on a mushaf page: a line of text, or the header of a surah that
/// begins on this page (the UI draws the name and bismillah).
class MushafPageItem {
  const MushafPageItem.line(this.text) : surah = null;
  const MushafPageItem.surah(this.surah) : text = '';

  final String text;
  final int? surah;

  bool get isSurahHeader => surah != null;
}

/// One of the 604 pages of the Madinah mushaf.
///
/// The page breaks are the release's own explicit page breaks. The line breaks
/// inside a page are not in the release: they are reconstructed from the
/// document's line breaks, paragraph boundaries and surah headings, and
/// validated against the King Fahd print for all 6,236 ayahs
/// (layers.derived.line in the approved file, 6,236 of 6,236 agreeing).
class MushafPage {
  const MushafPage(this.number, this.items);

  final int number;
  final List<MushafPageItem> items;
}

/// Quran text for the reader from the approved source file itself:
/// assets/data/quran_ws_hafs.json, the byte-identical copy of quran.ws Quran
/// Text `data/mushaf/hafs.json` (CC BY 4.0; the text is the King Fahd
/// Glorious Quran Printing Complex Hafs 3.0, Madinah Mushaf). It is read as
/// the file ships: words, and the 4,517 waqf/hizb/sajdah signs re-attached
/// from the `marks` layer exactly as the file's own reattachment note
/// prescribes. If that file is missing or unusable the reader falls back to
/// assets/data/quran_kfgqpc.txt (the same text, extracted from the Complex's
/// document) and then to the Tanzil text, which is also the source of the
/// frequency list and the word meanings.
class QuranRepo {
  QuranRepo._();
  static final QuranRepo instance = QuranRepo._();

  late final Map<int, List<String>> _ayahs;
  Map<int, List<String>>? _complex;
  Map<int, List<String>>? _approved;
  List<MushafPage>? _pages;
  List<int>? _pageStarts;
  List<int>? _ayahStarts;
  final Map<String, Map<int, List<String>>> _byRiwayah = {};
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

  static Map<int, List<String>> _parse(String raw) {
    final map = <int, List<String>>{};
    for (final line in const LineSplitter().convert(raw)) {
      if (line.isEmpty || line.startsWith('#')) continue;
      final p = line.split('|');
      if (p.length < 3) continue;
      (map[int.parse(p[0])] ??= []).add(p.sublist(2).join('|'));
    }
    return map;
  }

  /// Parse the quran.ws mushaf file into per-surah ayah strings.
  ///
  /// The file keeps the signs out of the words: `words` is a flat list of
  /// 77,432 word strings and `marks` lists [word position, mark type] pairs.
  /// Its `layers.text.reattach` note says how to print what the release
  /// prints: a mark whose side is "after" is appended to its word with no
  /// space, and a mark whose side is "before" (۞) is written before the word,
  /// separated by a space. Anything unexpected returns null so the reader
  /// falls back instead of showing a partial text.
  static Map<int, List<String>>? _parseMushaf(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return null;
    final words = decoded['words'];
    final starts = decoded['ayah_starts'];
    final types = decoded['mark_types'];
    final surahs = decoded['surahs'];
    final rawMarks = decoded['marks'];
    if (words is! List || starts is! List || types is! List) return null;
    if (surahs is! List || rawMarks is! List) return null;
    if (surahs.length != surahMeta.length) return null;

    final w = words.cast<String>();
    final st = starts.cast<int>();
    final before = <int, String>{};
    final after = <int, String>{};
    for (final m in rawMarks.cast<List>()) {
      final t = types[m[1] as int];
      if (t is! Map) return null;
      final sign = t['sign'] as String;
      final pos = m[0] as int;
      if (t['side'] == 'before') {
        final prev = before[pos];
        before[pos] = prev == null ? sign : '$prev $sign';
      } else {
        after[pos] = '${after[pos] ?? ''}$sign';
      }
    }

    String render(int ayah) {
      final w0 = st[ayah];
      final w1 = ayah + 1 < st.length ? st[ayah + 1] : w.length;
      final b = StringBuffer();
      for (var i = w0; i < w1; i++) {
        if (i > w0) b.write(' ');
        final pre = before[i];
        if (pre != null) {
          b.write(pre);
          b.write(' ');
        }
        b.write(w[i]);
        final post = after[i];
        if (post != null) b.write(post);
      }
      return b.toString();
    }

    final out = <int, List<String>>{};
    var ayah = 0;
    for (var s = 0; s < surahs.length; s++) {
      final meta = surahs[s];
      if (meta is! Map) return null;
      final n = meta['ayah_count'] as int;
      out[s + 1] = [for (var k = 0; k < n; k++) render(ayah++)];
    }
    // Every ayah of the file must be covered by a surah, no more, no fewer.
    if (ayah != starts.length) return null;
    return out;
  }

  /// The page layout of the approved file: its 604 explicit pages, each split
  /// into 8,820 lines that the release reconstructs and validates rather than
  /// encodes (see [MushafPage]), with each ayah's number after its last word. Returns null on anything unexpected, so the page view
  /// simply stays off rather than showing a wrong layout.
  static List<MushafPage>? _parsePages(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return null;
    final words = decoded['words'];
    final pageStarts = decoded['page_starts'];
    final lineStarts = decoded['line_starts'];
    final ayahStarts = decoded['ayah_starts'];
    final surahStarts = decoded['surah_starts'];
    final surahs = decoded['surahs'];
    final types = decoded['mark_types'];
    final rawMarks = decoded['marks'];
    if (words is! List || pageStarts is! List || lineStarts is! List) return null;
    if (ayahStarts is! List || surahStarts is! List || surahs is! List) {
      return null;
    }
    if (types is! List || rawMarks is! List) return null;

    final w = words.cast<String>();
    final ps = pageStarts.cast<int>();
    final ls = lineStarts.cast<int>();
    final as = ayahStarts.cast<int>();
    final ss = surahStarts.cast<int>();

    final before = <int, String>{};
    final after = <int, String>{};
    for (final m in rawMarks.cast<List>()) {
      final t = types[m[1] as int];
      if (t is! Map) return null;
      final sign = t['sign'] as String;
      final pos = m[0] as int;
      if (t['side'] == 'before') {
        final prev = before[pos];
        before[pos] = prev == null ? sign : '$prev $sign';
      } else {
        after[pos] = '${after[pos] ?? ''}$sign';
      }
    }

    // Word index of the last word of each ayah -> that ayah's number in its
    // surah, which is what the page shows after the word.
    final endAyah = <int, int>{};
    var ayah = 0;
    for (final meta in surahs) {
      if (meta is! Map) return null;
      final n = meta['ayah_count'] as int;
      for (var k = 0; k < n; k++) {
        final next = ayah + 1 < as.length ? as[ayah + 1] : w.length;
        endAyah[next - 1] = k + 1;
        ayah++;
      }
    }
    if (ayah != as.length) return null;

    final surahAt = <int, int>{
      for (var s = 0; s < ss.length; s++) ss[s]: s + 1,
    };

    const arabicDigits = '\u0660\u0661\u0662\u0663\u0664\u0665\u0666\u0667\u0668\u0669';
    String digits(int n) => n
        .toString()
        .split('')
        .map((d) => arabicDigits[int.parse(d)])
        .join();

    final pages = <MushafPage>[];
    for (var p = 0; p < ps.length; p++) {
      final from = ps[p];
      final to = p + 1 < ps.length ? ps[p + 1] : w.length;
      final items = <MushafPageItem>[];
      final header = surahAt[from];
      if (header != null) items.add(MushafPageItem.surah(header));

      final starts = <int>[
        for (var i = 0; i < ls.length; i++)
          if (ls[i] >= from && ls[i] < to) i,
      ];
      for (var li = 0; li < starts.length; li++) {
        final lineStart = ls[starts[li]];
        final lineEnd = starts[li] + 1 < ls.length
            ? (ls[starts[li] + 1] > to ? to : ls[starts[li] + 1])
            : w.length;
        var b = StringBuffer();
        for (var i = lineStart; i < lineEnd; i++) {
          // A surah that starts here takes a header: the page-top one is
          // already in, any other closes the current line first.
          if (surahAt.containsKey(i) && i != from) {
            if (b.isNotEmpty) items.add(MushafPageItem.line(b.toString()));
            b = StringBuffer();
            items.add(MushafPageItem.surah(surahAt[i]!));
          } else if (b.isNotEmpty) {
            b.write(' ');
          }
          final pre = before[i];
          if (pre != null) {
            b.write(pre);
            b.write(' ');
          }
          b.write(w[i]);
          final post = after[i];
          if (post != null) b.write(post);
          final n = endAyah[i];
          // The end-of-ayah mark, then the number: the shipped KFGQPC font has
          // U+06DD and the Arabic-Indic digits but not the ornate brackets.
          if (n != null) b.write('\u06DD${digits(n)}');
        }
        if (b.isNotEmpty) items.add(MushafPageItem.line(b.toString()));
      }
      pages.add(MushafPage(p + 1, items));
    }
    return pages;
  }

  static int globalAyah(int surah, int ayah) => _offset[surah - 1] + ayah;

  Future<void> load([AssetBundle? bundle]) async {
    if (_loaded) return;
    final b = bundle ?? rootBundle;
    final raw = await b.loadString('assets/data/quran_uthmani.txt');
    final map = _parse(raw);
    _ayahs = map;
    try {
      final hafsRaw = await b.loadString('assets/data/quran_ws_hafs.json');
      final hafs = _parseMushaf(hafsRaw);
      // Hafs is the app's learning text, so it must match the official counts
      // the lessons and quizzes are built on.
      if (hafs != null &&
          hafs.length == surahMeta.length &&
          hafs.entries.every(
            (e) => e.value.length == surahMeta[e.key - 1].ayahCount,
          )) {
        _approved = hafs;
        _byRiwayah['hafs'] = hafs;
        _pages = _parsePages(hafsRaw);
        final decoded = jsonDecode(hafsRaw);
        if (decoded is Map<String, dynamic>) {
          final ps = decoded['page_starts'];
          final as = decoded['ayah_starts'];
          if (ps is List && as is List) {
            _pageStarts = ps.cast<int>();
            _ayahStarts = as.cast<int>();
          }
        }
      } else {
        _approved = null;
      }
    } catch (_) {
      _approved = null; // fall back to the extracted King Fahd Complex text
    }
    try {
      _complex = _parse(await b.loadString('assets/data/quran_kfgqpc.txt'));
      if (_complex!.length != 114 ||
          _complex!.values.fold<int>(0, (a, l) => a + l.length) != 6236) {
        _complex = null;
      }
    } catch (_) {
      _complex = null; // fall back to the Tanzil text
    }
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

  /// True when the reader text is the approved quran.ws file itself.
  bool get usesApprovedSource => _approved != null;

  /// True when the reader has a King Fahd Complex text (approved source or
  /// the copy extracted from the Complex's document).
  bool get usesComplexText => _approved != null || _complex != null;

  /// The 604 pages of the mushaf, or null when the approved file is not the one
  /// in use (the page layout ships only with that file).
  ///
  /// Wording rule for anything the user sees: the pages are the release's, but
  /// the line breaks inside them are reconstructed and validated against the
  /// King Fahd print. A caption may say that. It must never call this a printed
  /// or exact print layout, because the release does not encode printed lines.
  List<MushafPage>? get mushafPages => _pages;

  /// Number of pages in the page layout, or 0 when it is not available.
  int get pageCount => _pages?.length ?? 0;

  /// The 1-based page that holds [ayah] of [surah], or null when the page
  /// layout is not available. The ayah's own first word decides, so a page
  /// break inside an ayah leaves the ayah on the page where it starts.
  int? pageForAyah(int surah, int ayah) {
    final pages = _pageStarts;
    final ayahs = _ayahStarts;
    if (pages == null || ayahs == null) return null;
    if (surah < 1 || surah > 114 || ayah < 1) return null;
    if (ayah > surahMeta[surah - 1].ayahCount) return null;
    final g = globalAyah(surah, ayah);
    if (g < 1 || g > ayahs.length) return null;
    final word = ayahs[g - 1];
    var lo = 0;
    var hi = pages.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) ~/ 2;
      if (pages[mid] <= word) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo + 1;
  }

  /// Ayah text for the reader: the approved quran.ws hafs.json text, unchanged
  /// (render with [AppText.quran]); the extracted King Fahd Complex text if
  /// that file is unusable, then the Tanzil text. Like [ayah], it drops the
  /// bismillah prefixed to ayah 1.
  String ayahDisplay(int surah, int number) {
    // The approved file carries no surah-opening bismillah: ayah 1 of every
    // surah but Fatihah starts with the surah's own first word, and the
    // basmalah appears only as 1:1 and inside 27:30. So its text is returned
    // exactly as it ships.
    final approved = _approved;
    if (approved != null) return approved[surah]![number - 1];
    final c = _complex;
    if (c == null) return ayah(surah, number);
    final text = c[surah]![number - 1];
    if (number == 1 && surah != 1 && surah != 9) {
      return text.split(' ').skip(bismillahWords).join(' ');
    }
    return text;
  }

  String get bismillahDisplay {
    final c = _approved ?? _complex;
    return c == null ? bismillah : c[1]![0];
  }

  String get bismillah => _ayahs[1]![0];

  int ayahCount(int surah) => _ayahs[surah]!.length;

  /// Test hook: sum of all ayahs.
  int get totalAyahs => _ayahs.values.fold(0, (a, l) => a + l.length);

  /// True when this riwayah's text is loaded and can be shown.
  bool hasRiwayah(String key) => _byRiwayah.containsKey(key);

  /// Load one riwayah's text from its shipped file. Hafs is loaded at start.
  Future<void> loadRiwayah(String key) async {
    if (_byRiwayah.containsKey(key)) return;
    final info = riwayahInfo(key);
    try {
      final parsed = _parseMushaf(await rootBundle.loadString(info.asset));
      if (parsed != null) _byRiwayah[key] = parsed;
    } catch (_) {
      // leave it unloaded; the reader keeps the default text
    }
  }

  /// The ayahs of one surah in the given riwayah, as the file ships them.
  /// Falls back to Hafs when that riwayah is not loaded.
  List<String> surahAyahs(String key, int surah) {
    final m = _byRiwayah[key] ?? _approved;
    if (m != null) return m[surah] ?? const [];
    return const [];
  }

  int ayahCountFor(String key, int surah) => surahAyahs(key, surah).length;
}
