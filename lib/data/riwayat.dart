/// The riwayat the reader can show, and where each one's surah audio streams
/// from.
///
/// Text: quran.ws Quran Text, https://github.com/quran-ws/quran-text, files
/// `data/mushaf/{key}.json` at commit c3b19838 (7 Dec 2026). Each file is
/// shipped byte-identical as `assets/data/quran_ws_{key}.json`; the SHA-256 of
/// every one is recorded in `docs/quran_verification.json` and checked by
/// `tool/quran_gate.py`. The text is the King Fahd Complex's own release.
///
/// Audio: mp3quran.net, one MP3 per surah, `https://cdn.mp3quran.net/audio/
/// {reciter}/r{n}/{sss}.mp3`. mp3quran states on
/// https://www.mp3quran.net/eng/privacy that anyone may copy or use any link,
/// and the Arabic contact page adds "even for commercial purposes". Their
/// files are surah-level, so a riwayah other than Hafs plays a whole surah
/// rather than ayah by ayah.
class RiwayahInfo {
  const RiwayahInfo({
    required this.key,
    required this.nameEn,
    required this.nameAr,
    required this.ayahCount,
    required this.streamBase,
    required this.reciter,
    required this.fontFamily,
  });

  /// File key in quran.ws `data/mushaf/` and in `docs/quran_verification.json`.
  final String key;
  final String nameEn;
  final String nameAr;

  /// Ayahs in this riwayah's own counting system.
  final int ayahCount;

  /// mp3quran folder, empty when no stream is offered for this riwayah.
  final String streamBase;
  final String reciter;

  /// The King Fahd Complex font this riwayah's text needs, registered in
  /// pubspec.yaml. Its marks only render correctly in its own font.
  final String fontFamily;

  String get asset => 'assets/data/quran_ws_$key.json';
  bool get hasStream => streamBase.isNotEmpty;

  String surahUrl(int surah) =>
      '$streamBase${surah.toString().padLeft(3, '0')}.mp3';
}

const List<RiwayahInfo> riwayat = [
  RiwayahInfo(
    key: 'hafs',
    nameEn: 'Hafs',
    nameAr: 'حفص',
    ayahCount: 6236,
    streamBase: '',
    reciter: '',
    fontFamily: 'KFGQPCHafs',
  ),
  RiwayahInfo(
    key: 'warsh',
    nameEn: 'Warsh',
    nameAr: 'ورش',
    ayahCount: 6214,
    streamBase: 'https://cdn.mp3quran.net/audio/mahmoud-husary/r3/',
    reciter: 'Mahmoud Khalil Al-Husary',
    fontFamily: 'KFGQPCWarsh',
  ),
  // mp3quran moshaf 211: "Rewayat Aldori A'n Abi Amr - Murattal".
  RiwayahInfo(
    key: 'duri',
    nameEn: 'ad-Duri',
    nameAr: 'الدوري',
    ayahCount: 6217,
    streamBase: 'https://cdn.mp3quran.net/audio/fateh-zubair/r1/',
    reciter: 'Alfateh Alzubair',
    fontFamily: 'KFGQPCDouri',
  ),
  RiwayahInfo(
    key: 'qalun',
    nameEn: 'Qalun',
    nameAr: 'قالون',
    ayahCount: 6214,
    streamBase: 'https://cdn.mp3quran.net/audio/mahmoud-husary/r5/',
    reciter: 'Mahmoud Khalil Al-Husary',
    fontFamily: 'KFGQPCQaloun',
  ),
  // mp3quran moshaf 65: "Rewayat Assosi A'n Abi Amr - Murattal".
  RiwayahInfo(
    key: 'susi',
    nameEn: 'al-Susi',
    nameAr: 'السوسي',
    ayahCount: 6218,
    streamBase: 'https://cdn.mp3quran.net/audio/abdulrasheed-sufi/r2/',
    reciter: 'Abdulrasheed Soufi',
    fontFamily: 'KFGQPCSousi',
  ),
];

RiwayahInfo riwayahInfo(String key) =>
    riwayat.firstWhere((r) => r.key == key, orElse: () => riwayat.first);
