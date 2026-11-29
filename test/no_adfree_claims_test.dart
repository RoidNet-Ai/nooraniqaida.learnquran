import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// No text the user can read may promise an ad-free app or say Pro removes
/// ads. Covers UI strings, store listings, fastlane metadata and the README,
/// in all 8 app languages. Competitor facts in docs/ are not scanned.
final _claims = RegExp(
  [
    r'remove[sd]? (the )?ads?\b', r'ad[- ]?free', r'without ads', r'\bno ads\b',
    r'hide (the )?(banner|ads)', r'hides? ads', r'removeads',
    r'reklams[ıi]z', r'reklam(lar[ıi])? (kald[ıi]r|kapat|yok)',
    r'بدون إعلانات', r'(إزالة|تزيل|يزيل|إلغاء|حذف) (ال)?إعلانات', r'خالٍ من الإعلانات',
    r'اشتہارات (ہٹا|کے بغیر|سے پاک)', r'بغیر اشتہار',
    r'sin (anuncios|publicidad)', r'(quita|elimina|quitar|eliminar)\w* (los )?anuncios',
    r'tanpa iklan', r'(menghapus|hilangkan|menghilangkan|bebas) iklan',
    r'sans (publicit|pub\b)', r'(supprime|retire|enl[eè]ve)\w* (les )?publicit',
    r'werbefrei', r'keine werbung', r'ohne werbung', r'(entfernt|entfernen|blendet) werbung',
  ].join('|'),
  caseSensitive: false,
);

void main() {
  test('no ad-free claims in strings, listings, fastlane, README', () {
    final files = <File>[
      File('README.md'),
      for (final d in ['lib/core/l10n', 'store', 'fastlane', 'tool/listings'])
        if (Directory(d).existsSync())
          ...Directory(d)
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => RegExp(r'\.(dart|md|txt|py)$').hasMatch(f.path)),
      File('tool/s2.py'),
    ];
    final hits = <String>[];
    for (final f in files) {
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final m = _claims.firstMatch(lines[i]);
        if (m != null) hits.add('${f.path}:${i + 1}: ${m.group(0)}');
      }
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
  });
}
