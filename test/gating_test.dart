// Free tier is 35% of each section, floored, capped at 100 open items per
// section, with no ads and therefore no rewarded unlock in this app.
import 'package:flutter_test/flutter_test.dart';

import 'package:noorani_qaida/core/config/iap_config.dart';
import 'package:noorani_qaida/core/services/purchase_service.dart';
import 'package:noorani_qaida/data/curriculum.dart';
import 'package:noorani_qaida/data/msa_data.dart';
import 'package:noorani_qaida/data/quran_repo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async => QuranRepo.instance.load());

  group('freeCount: 35% floored, capped at 100', () {
    test('section sizes in this app', () {
      expect(IAPConfig.freeCount(34), 11); // Qaida lessons
      expect(IAPConfig.freeCount(94), 32); // core word meanings
      expect(IAPConfig.freeCount(30), 10); // frequent-word sets
      expect(IAPConfig.freeCount(7), 2); // MSA starter topics
    });

    test('floor and cap match the other apps', () {
      expect(IAPConfig.freeCount(40), 14);
      expect(IAPConfig.freeCount(195), 68);
      expect(IAPConfig.freeCount(404), 100); // cap, not 141
      expect(IAPConfig.freeCount(1500), 100);
    });
  });

  test('free constants match the real section totals', () {
    expect(IAPConfig.freeLessons, IAPConfig.freeCount(lessonCount));
    expect(
      IAPConfig.freeVocab,
      IAPConfig.freeCount(QuranRepo.instance.vocab.length),
    );
    expect(QuranRepo.instance.frequent.length ~/ 50, IAPConfig.wordSetCount);
    expect(IAPConfig.freeWordSets, IAPConfig.freeCount(IAPConfig.wordSetCount));
    expect(IAPConfig.freeMsaTopics, IAPConfig.freeCount(msaTopics.length));
  });

  group('section boundaries without Pro', () {
    test('lessons 1-11 open, 12-34 locked', () {
      for (var n = 1; n <= lessonCount; n++) {
        expect(IAPConfig.lessonOpen(n, pro: false), n <= 11, reason: 'L$n');
      }
    });

    test('word sets 1-10 open, 11-30 locked', () {
      for (var i = 0; i < IAPConfig.wordSetCount; i++) {
        expect(IAPConfig.wordSetOpen(i, pro: false), i < 10, reason: 'set $i');
      }
    });

    test('MSA topics 1-2 open, 3-7 locked', () {
      for (var i = 0; i < msaTopics.length; i++) {
        expect(IAPConfig.msaTopicOpen(i, pro: false), i < 2, reason: 'msa $i');
      }
    });

    test('Pro opens everything', () {
      expect(IAPConfig.lessonOpen(34, pro: true), isTrue);
      expect(IAPConfig.wordSetOpen(29, pro: true), isTrue);
      expect(IAPConfig.msaTopicOpen(6, pro: true), isTrue);
    });
  });

  group('billing state', () {
    tearDown(() {
      PurchaseService.disabled = false;
      PurchaseService.state.value = const ProState();
    });

    test('billing unavailable: free open, paid locked', () {
      // RevenueCat init failure / no SDK key leaves purchases unavailable;
      // that must not unlock paid content for a non-subscriber.
      PurchaseService.disabled = true;
      PurchaseService.state.value = const ProState();
      expect(PurchaseService.available, isFalse);
      expect(PurchaseService.proUnlocked, isFalse);
      expect(
        IAPConfig.lessonOpen(11, pro: PurchaseService.proUnlocked),
        isTrue,
      );
      expect(
        IAPConfig.lessonOpen(12, pro: PurchaseService.proUnlocked),
        isFalse,
      );
    });

    test('cached/owned entitlement unlocks Pro even if billing is down', () {
      PurchaseService.disabled = true;
      PurchaseService.state.value = const ProState(pro: true);
      expect(PurchaseService.proUnlocked, isTrue);
      expect(
        IAPConfig.lessonOpen(34, pro: PurchaseService.proUnlocked),
        isTrue,
      );
    });
  });
}
