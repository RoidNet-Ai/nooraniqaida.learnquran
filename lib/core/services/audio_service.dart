import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';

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

/// Audio in two places only:
/// - Ayah recitation streams from the Quran Foundation audio host (it is not bundled
///   in the app).
/// - Letter names use the device's Arabic text-to-speech voice when one
///   exists. This is an approximation; recorded clips can replace it later.
class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  /// Set by tests: no plugin calls.
  static bool disabled = false;

  AudioPlayer? _player;
  FlutterTts? _tts;
  bool? _ttsArabic;
  final ValueNotifier<int?> playingGlobalAyah = ValueNotifier(null);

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
  }) async {
    if (disabled) return false;
    final g = QuranRepo.globalAyah(surah, ayah);
    try {
      final p = _player ??= AudioPlayer();
      await p.stop();
      playingGlobalAyah.value = g;
      await p.setUrl(ayahUrl(reciter, surah, ayah));
      await p.setSpeed(speed);
      await p.play();
      if (playingGlobalAyah.value == g) playingGlobalAyah.value = null;
      return true;
    } catch (e) {
      debugPrint('Audio: $e');
      playingGlobalAyah.value = null;
      return false;
    }
  }

  /// Plays one whole surah from mp3quran (surah-level, used by the riwayat
  /// whose audio is only published as one file per surah). Returns false when
  /// it could not be played.
  Future<bool> playSurahUrl(String url) async {
    if (disabled) return false;
    try {
      final p = _player ??= AudioPlayer();
      await p.stop();
      await p.setUrl(url);
      await p.play();
      return true;
    } catch (e) {
      debugPrint('Audio: $e');
      return false;
    }
  }

  Future<void> stop() async {
    playingGlobalAyah.value = null;
    await _player?.stop();
  }
}
