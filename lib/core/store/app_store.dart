import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  AppState copyWith({
    bool? onboarded,
    String? langCode,
    String? themeCode,
    double? textScale,
    double? arabicScale,
    bool? nastaliq,
    bool? showLatin,
    String? reciter,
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

  AppState _load() {
    Map<String, dynamic> json(String k) {
      try {
        return jsonDecode(_prefs.getString(k) ?? '{}') as Map<String, dynamic>;
      } catch (_) {
        return {}; // Corrupt saved data: start clean instead of crashing.
      }
    }

    return AppState(
      onboarded: _prefs.getBool('onboarded') ?? false,
      langCode: _prefs.getString('langCode') ?? 'system',
      themeCode: _prefs.getString('themeCode') ?? 'system',
      textScale: _prefs.getDouble('textScale') ?? 1.0,
      arabicScale: _prefs.getDouble('arabicScale') ?? 1.0,
      nastaliq: _prefs.getBool('nastaliq') ?? false,
      showLatin: _prefs.getBool('showLatin') ?? true,
      reciter: _validReciter(_prefs.getString('reciter')),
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
