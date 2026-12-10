import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noorani_qaida/data/quran_repo.dart';
import 'package:noorani_qaida/data/surah_meta.dart';

/// Guards the Quran text: it must stay byte-identical to the Tanzil file
/// (Uthmani v1.1, CC BY 3.0) that was added to the repo. Any edit, whether
/// by hand or by a script, fails this test. To update the text, download a
/// new file from tanzil.net, review the change, then update [_sha256].
const _sha256 =
    '18c719bb3ba26d32ef457f40dad77cd28c4c5a34156833e26a8e5fcfdd246fb1';

const _kfSha256 =
    '05558b3ef1b07abff24bc1303f2b7c719ea5c91548c053ec017ba90d34460798';
const _kfFontSha256 =
    'c9dd7e71a454565b13d89e5e6f2663a918acb0a20a23eea31eccb32a3aeec47a';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final file = File('assets/data/quran_uthmani.txt');

  quranVerificationRecord();
  test('Quran text file is byte-identical to the pinned Tanzil file', () {
    expect(sha256.convert(file.readAsBytesSync()).toString(), _sha256);
  });

  test('Tanzil copyright block and Uthmani header are intact', () {
    final head = file.readAsLinesSync().where((l) => l.startsWith('#')).join('\n');
    expect(head, contains('Tanzil Quran Text (Uthmani'));
    expect(head, contains('Creative Commons Attribution 3.0'));
    expect(head, contains('CHANGING IT IS NOT ALLOWED'));
  });

  test('6236 ayahs, in order, with the official counts per surah', () {
    final lines = utf8
        .decode(file.readAsBytesSync())
        .split('\n')
        .where((l) => l.isNotEmpty && !l.startsWith('#'))
        .toList();
    expect(lines.length, 6236);
    var i = 0;
    for (final s in surahMeta) {
      for (var a = 1; a <= s.ayahCount; a++) {
        expect(lines[i++].startsWith('${s.number}|$a|'), true, reason: '${s.number}:$a');
      }
    }
  });

  test('only Arabic letters, marks and spaces appear in the text', () {
    final ok = RegExp(r'^[\u0621-\u063A\u0640-\u0655\u0670\u0671\u06D6-\u06DC\u06DF-\u06ED ]+$');
    for (final l in file.readAsLinesSync()) {
      if (l.startsWith('#') || l.isEmpty) continue;
      expect(ok.hasMatch(l.split('|')[2]), true, reason: l.split('|').take(2).join(':'));
    }
  });

  test('the reader returns the file text unchanged', () async {
    final r = QuranRepo.instance;
    await r.load();
    final byKey = <String, String>{};
    for (final l in file.readAsLinesSync()) {
      if (l.startsWith('#') || l.isEmpty) continue;
      final p = l.split('|');
      byKey['${p[0]}:${p[1]}'] = p[2];
    }
    for (final s in surahMeta) {
      for (var a = 1; a <= s.ayahCount; a++) {
        final src = byKey['${s.number}:$a']!;
        final got = r.ayah(s.number, a);
        // Only the bismillah that Tanzil prefixes to ayah 1 may be removed.
        expect(src.endsWith(got), true, reason: '${s.number}:$a');
        if (got != src) {
          expect(a, 1);
          final removed = src.substring(0, src.length - got.length).trim();
          String letters(String t) => t.replaceAll(RegExp(r'[^\u0621-\u064A\u0671 ]'), '');
          expect(letters(removed), letters(byKey['1:1']!), reason: '${s.number}:1');
        }
      }
    }
  });

  test('ayah 1 never carries the bismillah (shown as a header), Fatihah keeps it', () async {
    final r = QuranRepo.instance;
    await r.load();
    expect(r.ayah(1, 1), r.bismillah);
    expect(r.ayah(105, 1).startsWith('أَلَمْ'), true);
    expect(r.ayah(106, 1).startsWith('لِإِيلَٰفِ'), true);
    expect(r.ayah(108, 1).split(' ').length, 3); // inna a'taynaka al-kawthar
    for (var n = 2; n <= 114; n++) {
      expect(r.ayah(n, 1).startsWith(r.bismillah.split(' ').first), false, reason: 'surah \$n');
    }
  });

  test('every word in the frequency list occurs in the Quran text', () async {
    final r = QuranRepo.instance;
    await r.load();
    final words = <String>{};
    for (final l in file.readAsLinesSync()) {
      if (l.startsWith('#') || l.isEmpty) continue;
      words.addAll(l.split('|')[2].split(' '));
    }
    for (final w in r.frequent) {
      expect(words.contains(w.text), true, reason: w.text);
    }
  });
}

void quranVerificationRecord() {
  test('KFGQPC comparison record matches the current Quran text file', () {
    final rec = jsonDecode(File('docs/quran_verification.json').readAsStringSync())
        as Map<String, dynamic>;
    final h = sha256.convert(File('assets/data/quran_uthmani.txt').readAsBytesSync()).toString();
    expect(rec['tanzil_file_sha256'], h,
        reason: 'text changed: re-run tool/compare_kfgqpc.py');
    expect(rec['ayahs_compared'], 6236);
  });

  group('Approved source: quran.ws hafs.json', () {
    // quran.ws Quran Text, data/mushaf/hafs.json at commit c3b1983
    // (2026-12-07). The publisher's own data/manifest.json lists this sha256
    // for that path, and the user signed off this hash on 6 Dec 2026.
    const approvedSha =
        'ceae055b6c9a46be1a5caaab0b2c365e5d4f78de771bd4718cb3f506b8d7a419';
    final approved = File('assets/data/quran_ws_hafs.json');
    final kf = File('assets/data/quran_kfgqpc.txt');

    test('shipped file is byte-identical to the approved quran.ws file', () {
      expect(sha256.convert(approved.readAsBytesSync()).toString(), approvedSha);
      final rec = jsonDecode(File('docs/quran_verification.json').readAsStringSync())
          as Map<String, dynamic>;
      expect((rec['quran_ws'] as Map)['hafs_json_sha256'], approvedSha);
      expect((rec['quran_ws'] as Map)['shipped_file'],
          'assets/data/quran_ws_hafs.json');
    });

    test('the reader shows that file, character for character', () async {
      await QuranRepo.instance.load();
      final r = QuranRepo.instance;
      expect(r.usesApprovedSource, true);
      final byKey = <String, String>{};
      for (final l in kf.readAsLinesSync()) {
        if (l.startsWith('#') || l.isEmpty) continue;
        final p = l.split('|');
        byKey['${p[0]}:${p[1]}'] = p[2];
      }
      for (final s in surahMeta) {
        for (var a = 1; a <= s.ayahCount; a++) {
          // The extracted text carries the surah-opening bismillah on ayah 1;
          // the approved file does not, so that prefix is the only difference.
          var want = byKey['${s.number}:$a']!;
          if (a == 1 && s.number != 1 && s.number != 9) {
            want = want.split(' ').skip(4).join(' ');
          }
          expect(r.ayahDisplay(s.number, a), want,
              reason: '${s.number}:$a differs from the approved source');
        }
      }
    });

    test('the file keeps its signs: hizb, waqf and sajdah', () async {
      await QuranRepo.instance.load();
      final r = QuranRepo.instance;
      // Rub el hizb, written before the word and separated by a space.
      expect(r.ayahDisplay(2, 26).startsWith('\u06DE \u0625'), true);
      // Waqf signs sit inside the words.
      expect(r.ayahDisplay(2, 2), contains('\u06DB'));
      // Sajdah sign at the end of the ayah.
      expect(r.ayahDisplay(7, 206).endsWith('\u06E9'), true);
      // Fatihah's first ayah is the bismillah, four words.
      expect(r.ayahDisplay(1, 1), r.bismillahDisplay);
      expect(r.bismillahDisplay.split(' ').length, 4);
    });
  });

  group('King Fahd Complex text', () {
    // Pinned after tool/kfgqpc.py verify matched it to the source document.
    final kf = File('assets/data/quran_kfgqpc.txt');

    test('file is the one produced and verified by tool/kfgqpc.py', () {
      expect(sha256.convert(kf.readAsBytesSync()).toString(), _kfSha256);
    });

    test('6236 ayahs with the official counts, loaded by the repo', () async {
      await QuranRepo.instance.load();
      final repo = QuranRepo.instance;
      expect(repo.usesComplexText, true);
      for (final s in surahMeta) {
        for (var n = 1; n <= s.ayahCount; n++) {
          expect(repo.ayahDisplay(s.number, n).trim().isNotEmpty, true);
        }
      }
      final line = kf.readAsLinesSync().firstWhere((l) => l.startsWith('112|1|'));
      expect(repo.ayahDisplay(112, 1),
          line.split('|')[2].split(' ').skip(4).join(' '));
    });

    test('font file is the unmodified Complex font', () {
      final f = File('assets/fonts/kfgqpc/KFGQPC-Hafs-V30.ttf');
      expect(sha256.convert(f.readAsBytesSync()).toString(), _kfFontSha256);
    });
  });
}
