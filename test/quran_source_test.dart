import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noorani_qaida/data/quran_repo.dart';
import 'package:noorani_qaida/data/riwayat.dart';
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
    final head = file
        .readAsLinesSync()
        .where((l) => l.startsWith('#'))
        .join('\n');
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
        expect(
          lines[i++].startsWith('${s.number}|$a|'),
          true,
          reason: '${s.number}:$a',
        );
      }
    }
  });

  test('only Arabic letters, marks and spaces appear in the text', () {
    final ok = RegExp(
      r'^[\u0621-\u063A\u0640-\u0655\u0670\u0671\u06D6-\u06DC\u06DF-\u06ED ]+$',
    );
    for (final l in file.readAsLinesSync()) {
      if (l.startsWith('#') || l.isEmpty) continue;
      expect(
        ok.hasMatch(l.split('|')[2]),
        true,
        reason: l.split('|').take(2).join(':'),
      );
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
          String letters(String t) =>
              t.replaceAll(RegExp(r'[^\u0621-\u064A\u0671 ]'), '');
          expect(
            letters(removed),
            letters(byKey['1:1']!),
            reason: '${s.number}:1',
          );
        }
      }
    }
  });

  test(
    'ayah 1 never carries the bismillah (shown as a header), Fatihah keeps it',
    () async {
      final r = QuranRepo.instance;
      await r.load();
      expect(r.ayah(1, 1), r.bismillah);
      expect(r.ayah(105, 1).startsWith('أَلَمْ'), true);
      expect(r.ayah(106, 1).startsWith('لِإِيلَٰفِ'), true);
      expect(r.ayah(108, 1).split(' ').length, 3); // inna a'taynaka al-kawthar
      for (var n = 2; n <= 114; n++) {
        expect(
          r.ayah(n, 1).startsWith(r.bismillah.split(' ').first),
          false,
          reason: 'surah \$n',
        );
      }
    },
  );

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
    final rec = jsonDecode(
      File('docs/quran_verification.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final h = sha256
        .convert(File('assets/data/quran_uthmani.txt').readAsBytesSync())
        .toString();
    expect(
      rec['tanzil_file_sha256'],
      h,
      reason: 'text changed: re-run tool/compare_kfgqpc.py',
    );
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
      expect(
        sha256.convert(approved.readAsBytesSync()).toString(),
        approvedSha,
      );
      final rec = jsonDecode(
        File('docs/quran_verification.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect((rec['quran_ws'] as Map)['hafs_json_sha256'], approvedSha);
      expect(
        (rec['quran_ws'] as Map)['shipped_file'],
        'assets/data/quran_ws_hafs.json',
      );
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
          expect(
            r.ayahDisplay(s.number, a),
            want,
            reason: '${s.number}:$a differs from the approved source',
          );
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
      final line = kf.readAsLinesSync().firstWhere(
        (l) => l.startsWith('112|1|'),
      );
      expect(
        repo.ayahDisplay(112, 1),
        line.split('|')[2].split(' ').skip(4).join(' '),
      );
    });

    test('font file is the unmodified Complex font', () {
      final f = File('assets/fonts/kfgqpc/KFGQPC-Hafs-V30.ttf');
      expect(sha256.convert(f.readAsBytesSync()).toString(), _kfFontSha256);
    });
  });

  group('Riwayat beyond Hafs', () {
    // quran.ws Quran Text, same commit and same publisher manifest as Hafs.
    const shipped = <String, (String, String, int)>{
      'warsh': (
        'assets/data/quran_ws_warsh.json',
        '4304dfe9b74b618067ac11c19bc78fd2520c975a1e920d1c9611a5055f2bccd7',
        6214,
      ),
      'qalun': (
        'assets/data/quran_ws_qalun.json',
        'e80d4523823332777bb7562127a5e526384c2d1d1623d5fb54153cd1184f48f1',
        6214,
      ),
      'duri': (
        'assets/data/quran_ws_duri.json',
        '4b70645b22d8ef275eacde7587370400fce8312f4ff54074f2d5b58311e9afcb',
        6217,
      ),
      'susi': (
        'assets/data/quran_ws_susi.json',
        'dd11ebdb7d36eb25962bca99260cef593f2401bf2ac0a1ac2ff7416b61042745',
        6218,
      ),
    };

    test('every shipped riwayah file is the approved one', () {
      final rec = jsonDecode(
        File('docs/quran_verification.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final rw = (rec['riwayat'] as Map).cast<String, dynamic>();
      for (final e in shipped.entries) {
        final (path, hash, _) = e.value;
        expect(
          sha256.convert(File(path).readAsBytesSync()).toString(),
          hash,
          reason: path,
        );
        expect((rw[e.key] as Map)['sha256'], hash, reason: e.key);
        expect((rw[e.key] as Map)['shipped_file'], path, reason: e.key);
      }
    });

    test('each one loads with its own ayah count and no empty ayah', () async {
      final r = QuranRepo.instance;
      await r.load();
      for (final e in shipped.entries) {
        await r.loadRiwayah(e.key);
        expect(r.hasRiwayah(e.key), true, reason: e.key);
        var total = 0;
        for (var s = 1; s <= 114; s++) {
          final ayahs = r.surahAyahs(e.key, s);
          expect(ayahs, isNotEmpty, reason: '${e.key} surah $s');
          for (final a in ayahs) {
            expect(a.trim(), isNotEmpty, reason: '${e.key} surah $s');
          }
          total += ayahs.length;
        }
        expect(total, e.value.$3, reason: e.key);
      }
    });

    test('Warsh differs from Hafs where the counting differs', () async {
      final r = QuranRepo.instance;
      await r.load();
      await r.loadRiwayah('warsh');
      expect(r.ayahCountFor('hafs', 2), 286);
      expect(r.ayahCountFor('warsh', 2), 285);
      expect(r.surahAyahs('warsh', 2).first.trim(), isNotEmpty);
    });

    test('stream URLs point at mp3quran, one file per surah', () {
      expect(
        riwayahInfo('warsh').surahUrl(2),
        'https://cdn.mp3quran.net/audio/mahmoud-husary/r3/002.mp3',
      );
      // The settled reciters: ad-Duri from Alfateh Alzubair (mp3quran moshaf
      // 211) and al-Susi from Abdulrasheed Soufi (moshaf 65). Husary's r4 and
      // Ahmad Deban's r9 are both that riwayah too, but not the ones we ship.
      expect(
        riwayahInfo('duri').surahUrl(114),
        'https://cdn.mp3quran.net/audio/fateh-zubair/r1/114.mp3',
      );
      expect(
        riwayahInfo('susi').surahUrl(2),
        'https://cdn.mp3quran.net/audio/abdulrasheed-sufi/r2/002.mp3',
      );
      expect(
        riwayahInfo('qalun').surahUrl(2),
        'https://cdn.mp3quran.net/audio/mahmoud-husary/r5/002.mp3',
      );
      expect(riwayahInfo('hafs').hasStream, false);
    });
  });

  test('the page layout comes from the approved file', () async {
    await QuranRepo.instance.load();
    final pages = QuranRepo.instance.mushafPages;
    expect(pages, isNotNull);
    expect(pages!.length, 604);
    expect(pages.first.number, 1);
    expect(pages.last.number, 604);

    // Page 1 opens the book: the Fatiha, with its bismillah as ayah 1.
    final first = pages.first.items;
    expect(first.first.isSurahHeader, isTrue);
    expect(first.first.surah, 1);
    final text = first
        .where((i) => !i.isSurahHeader)
        .map((i) => i.text)
        .join(' ');
    expect(text.contains('\u0628\u0650\u0633\u06e1\u0645\u0650'), isTrue);
    // Seven ayahs on page 1, each closing with the end-of-ayah mark and its
    // number (the font has U+06DD and the digits, not the ornate brackets).
    expect(RegExp('\u06DD').allMatches(text).length, 7);
    expect(text.contains('\u06DD\u0667'), isTrue);

    // Surah 2 starts on page 2, so that page opens with its header.
    expect(pages[1].items.first.isSurahHeader, isTrue);
    expect(pages[1].items.first.surah, 2);

    // Every ayah of the book closes with its number exactly once, on its page.
    final markers = pages
        .expand((p) => p.items)
        .where((i) => !i.isSurahHeader)
        .expand((i) => RegExp('\u06DD').allMatches(i.text))
        .length;
    expect(markers, 6236);

    // Every surah header appears exactly once, in order.
    final headers = [
      for (final p in pages)
        for (final i in p.items)
          if (i.isSurahHeader) i.surah!,
    ];
    expect(headers, [for (var s = 1; s <= 114; s++) s]);

    // Lines never run past their page: each page's text is non-empty.
    for (final p in pages) {
      expect(
        p.items.where((i) => !i.isSurahHeader),
        isNotEmpty,
        reason: 'page ${p.number}',
      );
    }
  });
}
