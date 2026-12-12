import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';

import '../../data/curriculum.dart';
import '../../data/quran_repo.dart';
import '../config/app_config.dart';

/// A reciter available from the Quran Foundation audio host.
class Reciter {
  const Reciter(this.id, this.nameLat);
  final String id; // path on the audio host, e.g. Alafasy
  final String nameLat;
}

const List<Reciter> reciters = [
  Reciter('Alafasy', 'Mishary Alafasy'),
  Reciter('Sudais', 'Abdur-Rahman As-Sudais'),
  Reciter('Minshawi/Murattal', 'Mohamed Siddiq Al-Minshawi (Murattal)'),
  Reciter('AbdulBaset/Murattal', 'Abdul Basit (Murattal)'),
];

/// Audio in three places:
/// - Ayah recitation streams from the Quran Foundation audio host (it is not
///   bundled in the app).
/// - Qaida lesson items play bundled clips (assets/audio/lessons), so every
///   lesson has sound offline on every device. See docs/lesson_audio.md.
/// - The device Arabic text-to-speech voice is only a fallback.
class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  /// Set by tests: no plugin calls.
  static bool disabled = false;

  AudioPlayer? _player;
  FlutterTts? _tts;
  bool? _ttsArabic;

  /// Bumped by every new run and by [stop]; an older run sees the change and
  /// ends instead of playing over the new one.
  int _run = 0;
  final ValueNotifier<int?> playingGlobalAyah = ValueNotifier(null);

  /// Asset path of the lesson clip playing now, or null.
  final ValueNotifier<String?> playingLessonAsset = ValueNotifier(null);

  static String ayahUrl(String reciter, int surah, int ayah) {
    final s = surah.toString().padLeft(3, '0');
    final a = ayah.toString().padLeft(3, '0');
    return '${AppConfig.audioCdnBase}/$reciter/mp3/$s$a.mp3';
  }

  Future<bool> get letterAudioAvailable async {
    if (disabled) return false;
    if (_ttsArabic != null) return _ttsArabic!;
    try {
      _tts ??= FlutterTts();
      final r = await _tts!.isLanguageAvailable('ar');
      _ttsArabic = r == true || r == 1;
    } catch (_) {
      _ttsArabic = false;
    }
    return _ttsArabic!;
  }

  /// Plays the bundled clip for one lesson item's spoken form. Returns
  /// false when the clip could not be played.
  Future<bool> playLessonItem(String spoken) =>
      _playLessonAssets([lessonAudioAsset(spoken)]);

  /// Plays lesson clips in order (play-all), reporting each index as it
  /// starts. A newer run or [stop] cancels the rest.
  Future<bool> playLessonSequence(
    List<String> spokenForms, {
    void Function(int index)? onItem,
  }) => _playLessonAssets(
    [for (final f in spokenForms) lessonAudioAsset(f)],
    onItem: onItem,
  );

  Future<bool> _playLessonAssets(
    List<String> assets, {
    void Function(int index)? onItem,
  }) async {
    if (disabled || assets.isEmpty) return false;
    final run = ++_run;
    try {
      await _tts?.stop();
      final p = _player ??= AudioPlayer();
      await p.stop();
      for (var i = 0; i < assets.length && run == _run; i++) {
        playingLessonAsset.value = assets[i];
        onItem?.call(i);
        await p.setAsset(assets[i]);
        await p.setSpeed(1.0);
        await p.play();
      }
      return run == _run;
    } catch (e) {
      debugPrint('Lesson audio: $e');
      return false;
    } finally {
      if (run == _run) playingLessonAsset.value = null;
    }
  }

  /// Bundled clip when one exists, device voice otherwise (quiz prompts).
  Future<void> playSpokenOrTts(String spoken) async {
    if (await playLessonItem(spoken)) return;
    await speakLetter(spoken);
  }

  Future<void> speakLetter(String arabicName) async {
    if (!await letterAudioAvailable) return;
    try {
      await _tts!.setLanguage('ar');
      await _tts!.setSpeechRate(0.35);
      await _tts!.speak(arabicName);
    } catch (e) {
      debugPrint('TTS: $e');
    }
  }

  /// Plays one ayah. Returns false when it could not be played.
  Future<bool> playAyah(
    String reciter,
    int surah,
    int ayah, {
    double speed = 1.0,
    int repeat = 1,
  }) => playSequence(
    reciter: reciter,
    surah: surah,
    from: ayah,
    to: ayah,
    speed: speed,
    repeat: repeat,
  );

  /// Plays ayahs [from] to [to] in order, repeating each one [repeat] times at
  /// [speed]. Returns as soon as the first ayah has started, or false when it
  /// could not start; the rest of the run continues on its own.
  ///
  /// A newer run, [stop] or leaving the reader cancels an older one through
  /// [_run], so only the newest recitation is ever heard.
  Future<bool> playSequence({
    required String reciter,
    required int surah,
    required int from,
    required int to,
    double speed = 1.0,
    int repeat = 1,
  }) {
    if (disabled) return Future.value(false);
    final run = ++_run;
    final started = Completer<bool>();
    final p = _player ??= AudioPlayer();
    _playRange(p, run, reciter, surah, from, to, speed, repeat, started);
    return started.future;
  }

  Future<void> _playRange(
    AudioPlayer p,
    int run,
    String reciter,
    int surah,
    int from,
    int to,
    double speed,
    int repeat,
    Completer<bool> started,
  ) async {
    try {
      await p.stop();
      for (var n = from; n <= to && run == _run; n++) {
        playingGlobalAyah.value = QuranRepo.globalAyah(surah, n);
        await p.setUrl(ayahUrl(reciter, surah, n));
        await p.setSpeed(speed);
        if (!started.isCompleted) started.complete(true);
        for (var r = 0; r < repeat && run == _run; r++) {
          await p.seek(Duration.zero);
          // play() completes when the ayah ends or when it is stopped.
          await p.play();
        }
      }
    } catch (e) {
      debugPrint('Audio: $e');
    } finally {
      if (!started.isCompleted) started.complete(false);
      if (run == _run) playingGlobalAyah.value = null;
    }
  }

  /// Applies a new speed to whatever is playing right now.
  Future<void> setSpeed(double v) async {
    try {
      await _player?.setSpeed(v);
    } catch (e) {
      debugPrint('Audio: $e');
    }
  }

  /// Plays one whole surah from mp3quran (surah-level, used by the riwayat
  /// whose audio is only published as one file per surah). Returns false when
  /// it could not be played.
  Future<bool> playSurahUrl(String url, {double speed = 1.0}) async {
    if (disabled) return false;
    final run = ++_run;
    try {
      final p = _player ??= AudioPlayer();
      await p.stop();
      await p.setUrl(url);
      await p.setSpeed(speed);
      await p.play();
      return true;
    } catch (e) {
      debugPrint('Audio: $e');
      return false;
    } finally {
      if (run == _run) playingGlobalAyah.value = null;
    }
  }

  /// Stops the recitation and cancels any run that is still queued.
  Future<void> stop() async {
    _run++;
    playingGlobalAyah.value = null;
    playingLessonAsset.value = null;
    await _tts?.stop();
    await _player?.stop();
  }
}
