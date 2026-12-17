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
    final ios = Directory('ios');
    for (final entity in ios.listSync(recursive: true)) {
      if (entity is! File) continue;
      if (entity.path.contains('Assets.xcassets')) continue;
      final content = entity.readAsStringSync();
      for (final term in banned) {
        expect(
          content.contains(term),
          isFalse,
          reason: '$term found in ${entity.path}',
        );
      }
    }
    final privacy = File(
      'ios/Runner/PrivacyInfo.xcprivacy',
    ).readAsStringSync();
    expect(
      privacy.contains('<key>NSPrivacyTracking</key>\n\t<false/>'),
      isTrue,
    );
  });
}
