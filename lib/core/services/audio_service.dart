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

/// How a playback request ended.
///
/// `interrupted` is benign: a newer tap, Listen-to-all sequencing or an
/// explicit stop superseded this run, so the sound the user asked for last
/// is the one playing. Only `failed` means playback genuinely could not
/// start and is worth an error message.
enum AudioOutcome { played, interrupted, failed }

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

  /// Classifies how a run ended. A superseded run or just_audio's
  /// [PlayerInterruptedException] (a load cut short by stop() or by the
  /// next source) is an interruption, never a failure worth reporting.
  static AudioOutcome outcomeFor({required bool superseded, Object? error}) {
    if (superseded || error is PlayerInterruptedException) {
      return AudioOutcome.interrupted;
    }
    if (error != null) return AudioOutcome.failed;
    return AudioOutcome.played;
  }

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

  /// Plays the bundled clip for one lesson item's spoken form.
  Future<AudioOutcome> playLessonItem(String spoken) =>
      _playLessonAssets([lessonAudioAsset(spoken)]);

  /// Plays lesson clips in order (play-all), reporting each index as it
  /// starts. A newer run or [stop] cancels the rest.
  Future<AudioOutcome> playLessonSequence(
    List<String> spokenForms, {
    void Function(int index)? onItem,
  }) => _playLessonAssets(
    [for (final f in spokenForms) lessonAudioAsset(f)],
    onItem: onItem,
  );

  Future<AudioOutcome> _playLessonAssets(
    List<String> assets, {
    void Function(int index)? onItem,
  }) async {
    if (disabled || assets.isEmpty) return AudioOutcome.failed;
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
      // A superseded run ends here because the newer tap or stop cut its
      // clip short; that is an interruption, not a playback failure.
      return outcomeFor(superseded: run != _run);
    } catch (e) {
      debugPrint('Lesson audio: $e');
      return outcomeFor(superseded: run != _run, error: e);
    } finally {
      if (run == _run) playingLessonAsset.value = null;
    }
  }

  /// Bundled clip when one exists, device voice otherwise (quiz prompts).
  Future<void> playSpokenOrTts(String spoken) async {
    // Fall back to the device voice only when the bundled clip genuinely
    // failed; an interrupted run means a newer sound took over.
    if (await playLessonItem(spoken) != AudioOutcome.failed) return;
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

  /// Plays one ayah.
  Future<AudioOutcome> playAyah(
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
  /// [speed]. Returns as soon as the first ayah has started; the rest of the
  /// run continues on its own.
  ///
  /// A newer run, [stop] or leaving the reader cancels an older one through
  /// [_run], so only the newest recitation is ever heard.
  Future<AudioOutcome> playSequence({
    required String reciter,
    required int surah,
    required int from,
    required int to,
    double speed = 1.0,
    int repeat = 1,
  }) {
    if (disabled) return Future.value(AudioOutcome.failed);
    final run = ++_run;
    final started = Completer<AudioOutcome>();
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
    Completer<AudioOutcome> started,
  ) async {
    try {
      await p.stop();
      for (var n = from; n <= to && run == _run; n++) {
        playingGlobalAyah.value = QuranRepo.globalAyah(surah, n);
        await p.setUrl(ayahUrl(reciter, surah, n));
        await p.setSpeed(speed);
        if (!started.isCompleted) started.complete(AudioOutcome.played);
        for (var r = 0; r < repeat && run == _run; r++) {
          await p.seek(Duration.zero);
          // play() completes when the ayah ends or when it is stopped.
          await p.play();
        }
      }
    } catch (e) {
      debugPrint('Audio: $e');
      if (!started.isCompleted) {
        started.complete(outcomeFor(superseded: run != _run, error: e));
      }
    } finally {
      if (!started.isCompleted) {
        started.complete(outcomeFor(superseded: run != _run));
      }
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
  /// whose audio is only published as one file per surah).
  Future<AudioOutcome> playSurahUrl(String url, {double speed = 1.0}) async {
    if (disabled) return AudioOutcome.failed;
    final run = ++_run;
    try {
      final p = _player ??= AudioPlayer();
      await p.stop();
      await p.setUrl(url);
      await p.setSpeed(speed);
      await p.play();
      return outcomeFor(superseded: run != _run);
    } catch (e) {
      debugPrint('Audio: $e');
      return outcomeFor(superseded: run != _run, error: e);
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
