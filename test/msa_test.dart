import 'package:flutter_test/flutter_test.dart';
import 'package:noorani_qaida/core/l10n/strings_en.dart';
import 'package:noorani_qaida/data/msa_data.dart';

void main() {
  test('every starter word has all glosses and vowelled Arabic', () {
    final seen = <String>{};
    for (final t in msaTopics) {
      expect(enStrings.containsKey(t.titleKey), true, reason: t.titleKey);
      for (final w in t.words) {
        expect(seen.add(w.ar), true, reason: 'duplicate ${w.ar}');
        for (final l in ['en', 'tr', 'ur', 'id', 'fr', 'de', 'es', 'bn']) {
          expect(w.gloss[l]?.trim().isNotEmpty, true, reason: '${w.ar} $l');
        }
        expect(
          RegExp(r'^[\u0621-\u064A\u0671 ]+$')
              .hasMatch(w.ar.replaceAll(RegExp(r'[\u064B-\u0652\u0670]'), '')),
          true,
          reason: w.ar,
        );
        // Each multi-letter word carries at least one vowel mark.
        if (w.ar.length > 2) {
          expect(RegExp(r'[\u064B-\u0652]').hasMatch(w.ar), true, reason: w.ar);
        }
      }
    }
    expect(seen.length, 46);
  });
}
