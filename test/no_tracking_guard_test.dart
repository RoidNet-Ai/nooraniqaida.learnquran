import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// This app has no ads, no analytics and no tracking (owner rule).
// A leftover NSUserTrackingUsageDescription in InfoPlist.strings caused
// an App Review Guideline 2.1 rejection, so guard against regressions.
void main() {
  test('no ATT/advertising declarations in iOS config', () {
    const banned = [
      'NSUserTrackingUsageDescription',
      'SKAdNetworkItems',
      'GADApplicationIdentifier',
      'AppTrackingTransparency',
    ];
    for (final entity in Directory('ios').listSync(recursive: true)) {
      if (entity is! File) continue;
      if (entity.path.contains('Assets.xcassets')) continue;
      final content = entity.readAsStringSync();
      for (final term in banned) {
        final found = content.contains(term);
        expect(found, isFalse, reason: '$term in ${entity.path}');
      }
    }
    final privacyFile = File('ios/Runner/PrivacyInfo.xcprivacy');
    final privacy = privacyFile.readAsStringSync();
    final trackingOff = privacy.contains(
      '<key>NSPrivacyTracking</key>\n\t<false/>',
    );
    expect(trackingOff, isTrue);
  });

  test('Android manifest strips the AD_ID permission', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('com.google.android.gms.permission.AD_ID'));
    expect(manifest, contains('tools:node="remove"'));
  });
}
