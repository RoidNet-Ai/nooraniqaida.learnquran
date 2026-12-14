import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

// Rule (RoidNet-Agent-Rule, rules/ads-and-monetization.md): where the free tier
// shows ads, "Remove all ads" is listed among the Pro benefits in every language,
// and what is banned is "ad-free" wording and promises that there are no ads.
//
// The two halves of that rule are not the same kind of statement, so they are not
// checked the same way here:
//   - "ad-free" is marketing wording about the product, so it is banned in every
//     repo whether or not this build shows an ad.
//   - "there are no ads" is a fact about the build. It is only false where the app
//     actually ships an ads SDK, so that half runs only there, and when it is
//     skipped this test prints why. A guard that goes quiet looks exactly like a
//     guard that passed, which is how a silent skip becomes a silent hole.
// The allowed Pro-benefit phrases are stripped before matching.
/// True when this app actually ships an ads SDK: the package in pubspec.yaml, or the
/// AdMob application id in the Android manifest. Either one means an ad can appear.
bool shipsAds() {
  final pubspec = File('pubspec.yaml');
  if (pubspec.existsSync() &&
      pubspec.readAsStringSync().contains('google_mobile_ads')) {
    return true;
  }
  final manifest = File('android/app/src/main/AndroidManifest.xml');
  if (manifest.existsSync() &&
      manifest.readAsStringSync().contains(
        'com.google.android.gms.ads.APPLICATION_ID',
      )) {
    return true;
  }
  return false;
}

void main() {
  final allowed = RegExp(
    r'remove all ads|tüm reklamları kaldır|إزالة جميع الإعلانات|إزالة كل الإعلانات|'
    r'supprimer toutes les publicités|hapus semua iklan|semua iklan dihapus|'
    r'tüm reklamları kaldırma|সব বিজ্ঞাপন সরান|সব বিজ্ঞাপন সরিয়ে ফেলুন|'
    r'تمام اشتہارات ہٹائیں|eliminar todos los anuncios|remover todos os anúncios',
    caseSensitive: false,
  );
  // Marketing wording: banned everywhere.
  final adFreeWording = RegExp(
    r'ad[\s-]?free|libre de anuncios|reklams[ıi]z|'
    r'বিজ্ঞাপন[- ]?মুক্ত|विज्ञापन[- ]?मुक्त',
    caseSensitive: false,
  );
  // Statements of fact about the build: banned only where the app ships ads.
  final noAdsClaim = RegExp(
    r'without ads|no ads|zero ads|ads[\s-]?removal|hide (the )?(banner|ads)|block ads|'
    r'بدون إعلانات|بلا إعلانات|خالٍ من الإعلانات|إخفاء الإعلانات|'
    r'sin anuncios|sem (an[uú]ncios|propaganda)|'
    r'reklam yok|sans publicit|tanpa iklan|'
    r'विज्ञापन[- ]?हटा|बिना विज्ञापन',
    caseSensitive: false,
  );

  test('no ad-free claims in code, store text or docs', () {
    final ads = shipsAds();
    if (ads) {
      debugPrint(
        'ads SDK present: both the ad-free wording check and the no-ads '
        'statement check run.',
      );
    } else {
      debugPrint(
        'skipped the no-ads statement check: this repo ships no ads SDK '
        '(no google_mobile_ads in pubspec.yaml and no '
        'com.google.android.gms.ads.APPLICATION_ID in the Android manifest), so a '
        'statement that there are no ads is true here. The ad-free wording check '
        'still runs.',
      );
    }
    final hits = <String>[];
    void scan(File f) {
      if (!RegExp(r'\.(dart|txt|md|json|yaml|arb|py)$').hasMatch(f.path)) {
        return;
      }
      if (f.path.contains('questions/') || f.path.contains('tool/')) return;
      var text = f.readAsStringSync();
      if (f.path.endsWith('.dart')) {
        text = text
            .split('\n')
            .where((l) => !l.trimLeft().startsWith('//'))
            .join('\n');
      }
      text = text.replaceAll(allowed, '');
      for (final m in adFreeWording.allMatches(text)) {
        hits.add('${f.path}: ${m.group(0)}');
      }
      if (ads) {
        for (final m in noAdsClaim.allMatches(text)) {
          hits.add('${f.path}: ${m.group(0)}');
        }
      }
    }

    for (final dir in ['lib', 'fastlane', 'assets', 'store']) {
      final d = Directory(dir);
      if (!d.existsSync()) continue;
      d.listSync(recursive: true).whereType<File>().forEach(scan);
    }
    final readme = File('README.md');
    if (readme.existsSync()) scan(readme);
    expect(hits, isEmpty);
  });
}
