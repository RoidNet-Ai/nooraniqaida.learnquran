import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/quran_repo.dart';
import '../../data/riwayat.dart';
import '../l10n/strings.dart';

final prefsProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('override in main');
});

int dayNumber(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

const _reciterIds = [
  'Alafasy',
  'Sudais',
  'Minshawi/Murattal',
  'AbdulBaset/Murattal',
];

/// Old saved ids (from the previous audio host) fall back to the default.
String _validReciter(String? v) => _reciterIds.contains(v) ? v! : 'Alafasy';

String _validRiwayah(String? v) =>
    v != null && riwayat.any((r) => r.key == v) ? v : 'hafs';

class AppState {
  const AppState({
    this.onboarded = false,
    this.langCode = 'system',
    this.themeCode = 'system',
    this.textScale = 1.0,
    this.arabicScale = 1.0,
    this.nastaliq = false,
    this.showLatin = true,
    this.reciter = 'Alafasy',
    this.riwayah = 'hafs',
    this.playbackSpeed = 1.0,
    this.repeatAyah = 1,
    this.readerView = 'ayahs',
    this.lastSurah = 0,
    this.lastAyah = 0,
    this.bookmarks = const {},
    this.lessonBest = const {},
    this.srs = const {},
    this.xp = 0,
    this.streak = 0,
    this.lastDay = 0,
    this.ayahsRead = const {},
    this.setsDone = const {},
  });

  final bool onboarded;
  final String langCode; // 'system' or a supported code
  final String themeCode; // 'system' | 'light' | 'dark'
  final double textScale;
  final double arabicScale;
  final bool nastaliq; // Urdu Nastaliq script
  final bool showLatin; // show Latin readings next to Arabic
  final String reciter;

  /// Riwayah shown in the reader: 'hafs' (default) or another key from
  /// `lib/data/riwayat.dart`.
  final String riwayah;

  /// Recitation speed in the reader, one of [AppStore.speeds].
  final double playbackSpeed;

  /// How many times each ayah repeats before the reader moves on, one of
  /// [AppStore.repeats]. 1 means play once.
  final int repeatAyah;

  /// How the reader shows a surah: 'ayahs' (a card per ayah) or 'pages' (the
  /// mushaf page layout, when the approved file supplies it).
  final String readerView;

  /// Where the reader last stopped: 1 to 114, or 0 when nothing is recorded.
  final int lastSurah;
  final int lastAyah;

  /// Bookmarked ayahs as 'surah:ayah' keys.
  final Set<String> bookmarks;

  /// Best quiz score (0 to 100) per key: 'L3', 'A', 'V', 'S2'.
  final Map<String, int> lessonBest;

  /// Spaced review: question id to [box, dueDay].
  final Map<String, List<int>> srs;
  final int xp;
  final int streak;
  final int lastDay;

  /// Surah number to the ayah numbers marked as read.
  final Map<int, Set<int>> ayahsRead;
  final Map<String, int> setsDone;

  bool lessonDone(int n) => (lessonBest['L$n'] ?? -1) >= 70;

  bool isBookmarked(int surah, int ayah) => bookmarks.contains('$surah:$ayah');

  AppState copyWith({
    bool? onboarded,
    String? langCode,
    String? themeCode,
    double? textScale,
    double? arabicScale,
    bool? nastaliq,
    bool? showLatin,
    String? reciter,
    String? riwayah,
    double? playbackSpeed,
    int? repeatAyah,
    String? readerView,
    int? lastSurah,
    int? lastAyah,
    Set<String>? bookmarks,
    Map<String, int>? lessonBest,
    Map<String, List<int>>? srs,
    int? xp,
    int? streak,
    int? lastDay,
    Map<int, Set<int>>? ayahsRead,
    Map<String, int>? setsDone,
  }) => AppState(
    onboarded: onboarded ?? this.onboarded,
    langCode: langCode ?? this.langCode,
    themeCode: themeCode ?? this.themeCode,
    textScale: textScale ?? this.textScale,
    arabicScale: arabicScale ?? this.arabicScale,
    nastaliq: nastaliq ?? this.nastaliq,
    showLatin: showLatin ?? this.showLatin,
    reciter: reciter ?? this.reciter,
    riwayah: riwayah ?? this.riwayah,
    playbackSpeed: playbackSpeed ?? this.playbackSpeed,
    repeatAyah: repeatAyah ?? this.repeatAyah,
    readerView: readerView ?? this.readerView,
    lastSurah: lastSurah ?? this.lastSurah,
    lastAyah: lastAyah ?? this.lastAyah,
    bookmarks: bookmarks ?? this.bookmarks,
    lessonBest: lessonBest ?? this.lessonBest,
    srs: srs ?? this.srs,
    xp: xp ?? this.xp,
    streak: streak ?? this.streak,
    lastDay: lastDay ?? this.lastDay,
    ayahsRead: ayahsRead ?? this.ayahsRead,
    setsDone: setsDone ?? this.setsDone,
  );
}

final appProvider = NotifierProvider<AppStore, AppState>(AppStore.new);

/// Leitner boxes: days until the next review for box 0 to 4.
const List<int> _boxDays = [0, 1, 3, 7, 21];

class AppStore extends Notifier<AppState> {
  late SharedPreferences _prefs;

  @override
  AppState build() {
    _prefs = ref.read(prefsProvider);
    return _load();
  }

  /// Values the settings controls can show. A stored value outside these
  /// lists would leave a dropdown or a slider with nothing to show, so the
  /// load clamps it and writes the default back.
  static const themeCodes = {'system', 'light', 'dark'};
  static const textScaleMin = 0.85;
  static const textScaleStep = 0.05;
  static const textScaleMax = 1.4;
  static const arabicScaleMin = 0.8;
  static const arabicScaleStep = 0.1;
  static const arabicScaleMax = 1.6;

  /// Speeds and repeat counts the reader controls offer. A value outside these
  /// lists would leave a chip with nothing selected, so the load resets it.
  static const List<double> speeds = [0.5, 0.75, 1.0, 1.25, 1.5];
  static const List<int> repeats = [1, 2, 3, 5];

  /// Snaps [v] to the nearest slider step and keeps it inside the range.
  static double _snap(double v, double min, double step, double max) {
    if (v.isNaN || v.isInfinite) return min;
    final snapped = min + ((v - min) / step).round() * step;
    // Keep two decimals: 0.8 + 4 * 0.1 is 1.2000000000000002 in binary.
    return double.parse(snapped.clamp(min, max).toStringAsFixed(2));
  }

  AppState _load() {
    Map<String, dynamic> json(String k) {
      try {
        return jsonDecode(_prefs.getString(k) ?? '{}') as Map<String, dynamic>;
      } catch (_) {
        return {}; // Corrupt saved data: start clean instead of crashing.
      }
    }

    final lang = _prefs.getString('langCode') ?? 'system';
    final theme = _prefs.getString('themeCode') ?? 'system';
    final text = _prefs.getDouble('textScale') ?? 1.0;
    final arabic = _prefs.getDouble('arabicScale') ?? 1.0;
    final cleanLang = (lang == 'system' || supportedLangCodes.contains(lang))
        ? lang
        : 'system';
    final cleanTheme = themeCodes.contains(theme) ? theme : 'system';
    final cleanText = _snap(text, textScaleMin, textScaleStep, textScaleMax);
    final cleanArabic = _snap(
      arabic,
      arabicScaleMin,
      arabicScaleStep,
      arabicScaleMax,
    );
    final view = _prefs.getString('readerView') ?? 'ayahs';
    final cleanView = view == 'pages' ? 'pages' : 'ayahs';
    if (cleanView != view) _prefs.setString('readerView', cleanView);
    final storedSurah = _prefs.getInt('lastSurah') ?? 0;
    final storedAyah = _prefs.getInt('lastAyah') ?? 0;
    final cleanSurah = (storedSurah >= 1 && storedSurah <= 114)
        ? storedSurah
        : 0;
    final cleanAyah = cleanSurah == 0 ? 0 : (storedAyah >= 1 ? storedAyah : 1);
    final marks = <String>{};
    for (final m in _prefs.getStringList('bookmarks') ?? const <String>[]) {
      final parts = m.split(':');
      if (parts.length != 2) continue;
      final surah = int.tryParse(parts[0]);
      final ayah = int.tryParse(parts[1]);
      if (surah == null || ayah == null) continue;
      if (surah < 1 || surah > 114 || ayah < 1) continue;
      marks.add('$surah:$ayah');
    }
    final speed = _prefs.getDouble('playbackSpeed') ?? 1.0;
    final repeat = _prefs.getInt('repeatAyah') ?? 1;
    final cleanSpeed = speeds.contains(speed) ? speed : 1.0;
    final cleanRepeat = repeats.contains(repeat) ? repeat : 1;
    if (cleanLang != lang ||
        cleanTheme != theme ||
        cleanText != text ||
        cleanArabic != arabic ||
        cleanSpeed != speed ||
        cleanRepeat != repeat) {
      _prefs.setString('langCode', cleanLang);
      _prefs.setString('themeCode', cleanTheme);
      _prefs.setDouble('textScale', cleanText);
      _prefs.setDouble('arabicScale', cleanArabic);
      _prefs.setDouble('playbackSpeed', cleanSpeed);
      _prefs.setInt('repeatAyah', cleanRepeat);
    }
    return AppState(
      onboarded: _prefs.getBool('onboarded') ?? false,
      langCode: cleanLang,
      themeCode: cleanTheme,
      textScale: cleanText,
      arabicScale: cleanArabic,
      nastaliq: _prefs.getBool('nastaliq') ?? false,
      showLatin: _prefs.getBool('showLatin') ?? true,
      reciter: _validReciter(_prefs.getString('reciter')),
      riwayah: _validRiwayah(_prefs.getString('riwayah')),
      playbackSpeed: cleanSpeed,
      repeatAyah: cleanRepeat,
      readerView: cleanView,
      lastSurah: cleanSurah,
      lastAyah: cleanAyah,
      bookmarks: marks,
      lessonBest: json('lessonBest').map((k, v) => MapEntry(k, v as int)),
      srs: json('srs').map((k, v) => MapEntry(k, (v as List).cast<int>())),
      xp: _prefs.getInt('xp') ?? 0,
      streak: _prefs.getInt('streak') ?? 0,
      lastDay: _prefs.getInt('lastDay') ?? 0,
      ayahsRead: json(
        'ayahsRead',
      ).map((k, v) => MapEntry(int.parse(k), (v as List).cast<int>().toSet())),
      setsDone: json('setsDone').map((k, v) => MapEntry(k, v as int)),
    );
  }

  void _set(AppState s) => state = s;

  void completeOnboarding() {
    _set(state.copyWith(onboarded: true));
    _prefs.setBool('onboarded', true);
  }

  void setLang(String v) {
    _set(state.copyWith(langCode: v));
    _prefs.setString('langCode', v);
  }

  void setTheme(String v) {
    _set(state.copyWith(themeCode: v));
    _prefs.setString('themeCode', v);
  }

  void setTextScale(double v) {
    _set(state.copyWith(textScale: v));
    _prefs.setDouble('textScale', v);
  }

  void setArabicScale(double v) {
    _set(state.copyWith(arabicScale: v));
    _prefs.setDouble('arabicScale', v);
  }

  void setNastaliq(bool v) {
    _set(state.copyWith(nastaliq: v));
    _prefs.setBool('nastaliq', v);
  }

  void setShowLatin(bool v) {
    _set(state.copyWith(showLatin: v));
    _prefs.setBool('showLatin', v);
  }

  void setReciter(String v) {
    _set(state.copyWith(reciter: v));
    _prefs.setString('reciter', v);
  }

  /// Recitation speed for the reader. Only the offered speeds are accepted.
  void setPlaybackSpeed(double v) {
    if (!speeds.contains(v)) return;
    _set(state.copyWith(playbackSpeed: v));
    _prefs.setDouble('playbackSpeed', v);
  }

  /// How many times each ayah repeats. Only the offered counts are accepted.
  void setRepeatAyah(int v) {
    if (!repeats.contains(v)) return;
    _set(state.copyWith(repeatAyah: v));
    _prefs.setInt('repeatAyah', v);
  }

  /// Switches the reader between the ayah list and the mushaf pages.
  void setReaderView(String v) {
    if (v != 'ayahs' && v != 'pages') return;
    _set(state.copyWith(readerView: v));
    _prefs.setString('readerView', v);
  }

  /// Remembers where the reader stopped so the list can offer a way back.
  void markLastRead(int surah, int ayah) {
    if (surah < 1 || surah > 114 || ayah < 1) return;
    if (state.lastSurah == surah && state.lastAyah == ayah) return;
    _set(state.copyWith(lastSurah: surah, lastAyah: ayah));
    _prefs
      ..setInt('lastSurah', surah)
      ..setInt('lastAyah', ayah);
  }

  void toggleBookmark(int surah, int ayah) {
    if (surah < 1 || surah > 114 || ayah < 1) return;
    final key = '$surah:$ayah';
    final next = {...state.bookmarks};
    if (!next.remove(key)) next.add(key);
    _set(state.copyWith(bookmarks: next));
    _prefs.setStringList('bookmarks', next.toList());
  }

  /// Bookmarks in reading order: surah, then ayah.
  List<List<int>> get bookmarksInOrder {
    final keys = state.bookmarks.toList()
      ..sort((a, b) {
        final x = a.split(':').map(int.parse).toList();
        final y = b.split(':').map(int.parse).toList();
        return x[0] != y[0] ? x[0] - y[0] : x[1] - y[1];
      });
    return [for (final k in keys) k.split(':').map(int.parse).toList()];
  }

  /// Switches the reader text. The text is loaded before the setting changes,
  /// so the reader never shows an empty page.
  Future<void> setRiwayah(String v) async {
    if (v == state.riwayah) return;
    await QuranRepo.instance.loadRiwayah(v);
    if (!QuranRepo.instance.hasRiwayah(v)) return;
    _set(state.copyWith(riwayah: v));
    _prefs.setString('riwayah', v);
  }

  /// Records a finished quiz: best score, XP and the daily streak.
  void finishQuiz(String key, int percent, int correct) {
    final best = Map<String, int>.from(state.lessonBest);
    if (percent > (best[key] ?? -1)) best[key] = percent;
    final today = dayNumber(DateTime.now());
    var streak = state.streak;
    if (state.lastDay != today) {
      streak = state.lastDay == today - 1 ? streak + 1 : 1;
    }
    _set(
      state.copyWith(
        lessonBest: best,
        xp: state.xp + correct * 10,
        streak: streak,
        lastDay: today,
      ),
    );
    _prefs
      ..setString('lessonBest', jsonEncode(best))
      ..setInt('xp', state.xp)
      ..setInt('streak', streak)
      ..setInt('lastDay', today);
  }

  /// Updates the review box of one answered question.
  void recordAnswer(String id, bool correct) {
    final today = dayNumber(DateTime.now());
    final box = state.srs[id]?[0] ?? 0;
    final next = correct ? (box + 1).clamp(0, 4) : 0;
    final srs = Map<String, List<int>>.from(state.srs)
      ..[id] = [next, today + _boxDays[next]];
    _set(state.copyWith(srs: srs));
    _prefs.setString('srs', jsonEncode(srs));
  }

  void markAyah(int surah, int ayah, bool read) {
    final m = {
      for (final e in state.ayahsRead.entries) e.key: {...e.value},
    };
    final s = m.putIfAbsent(surah, () => {});
    read ? s.add(ayah) : s.remove(ayah);
    _set(state.copyWith(ayahsRead: m));
    _prefs.setString(
      'ayahsRead',
      jsonEncode({for (final e in m.entries) '${e.key}': e.value.toList()}),
    );
  }
}
