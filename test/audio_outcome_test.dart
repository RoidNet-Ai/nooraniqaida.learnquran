// Regression guard for the false "Could not play audio" toast: a run cut
// short by a newer tap, Listen-to-all sequencing or an explicit stop is an
// interruption, not a failure, and must never surface an error message.
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';

import 'package:noorani_qaida/core/l10n/strings.dart';
import 'package:noorani_qaida/core/services/audio_service.dart';

void main() {
  group('AudioService.outcomeFor', () {
    test('a run that finished on its own played', () {
      expect(
        AudioService.outcomeFor(superseded: false),
        AudioOutcome.played,
      );
    });

    test('a superseded run is interrupted, even without an error', () {
      // Tapping another tile (or stopping play-all) ends the older run's
      // play() future normally; that used to return false and toast.
      expect(
        AudioService.outcomeFor(superseded: true),
        AudioOutcome.interrupted,
      );
    });

    test('a load cut short by stop/next source is interrupted', () {
      expect(
        AudioService.outcomeFor(
          superseded: false,
          error: PlayerInterruptedException('interrupted'),
        ),
        AudioOutcome.interrupted,
      );
    });

    test('a superseded run that also threw is interrupted', () {
      expect(
        AudioService.outcomeFor(superseded: true, error: StateError('x')),
        AudioOutcome.interrupted,
      );
    });

    test('a genuine error on the current run failed', () {
      expect(
        AudioService.outcomeFor(superseded: false, error: StateError('x')),
        AudioOutcome.failed,
      );
    });
  });

  test('bundled-audio failure message does not blame the internet', () {
    for (final entry in allStrings.entries) {
      final message = entry.value['audioFailOffline'];
      expect(message, isNotNull, reason: entry.key);
      expect(message, isNotEmpty, reason: entry.key);
    }
    expect(
      allStrings['en']!['audioFailOffline'],
      isNot(contains('internet')),
    );
  });
}
