/// In-app purchases through RevenueCat. Nothing is created in the stores or in
/// RevenueCat by this code: product ids, entitlements and offerings are set up
/// later in the dashboards and read at runtime.
///
/// API keys are public SDK keys passed at build time:
///   --dart-define=RC_ANDROID_KEY=goog_xxx --dart-define=RC_IOS_KEY=appl_xxx
/// With no key, or when RevenueCat fails to initialise, the free tier
/// stays open and Pro content stays locked for non-subscribers; a cached
/// entitlement still unlocks Pro.
class IAPConfig {
  static const String rcAndroidKey = String.fromEnvironment('RC_ANDROID_KEY');
  static const String rcIosKey = String.fromEnvironment('RC_IOS_KEY');

  /// RevenueCat entitlement that unlocks all lessons.
  static const String entitlementPro = 'pro';

  /// Store product ids are not hardcoded; packages come from the RevenueCat
  /// offering. Android yearly id is nq.pro_yearly (Play id limit is 40 chars).
  /// Planned ids: nq.pro_yearly, lifetime one-time purchase.
  /// No monthly plan (decision 6 Dec, docs/release_prep.md: finite content).
  /// The paywall still renders a monthly package if an offering ever has one.
  static const String premiumStatusKey = 'is_premium';

  // Free tier: 35% of each section, floored, capped at 100 open items per
  // section (Muhammad's rule for his lesson/question apps). This app has
  // no ads, so there is no rewarded-ad unlock either.
  static const int freeLessons = 11; // of 34 Qaida lessons (floor 35%)
  static const int freeVocab = 32; // of 94 core word meanings
  static const int wordSetCount = 30; // 1,500 frequent forms, 50 per set
  static const int freeWordSets = 10; // of 30 frequent-word sets
  static const int freeMsaTopics = 2; // of 7 MSA starter topics
  // The whole Quran reader and the alphabet chart are free reference
  // material, so no surah or letter is locked.

  /// Open items for a section of [total]: 35% floored, at most 100.
  static int freeCount(int total) {
    final n = (total * 35) ~/ 100;
    return n > 100 ? 100 : n;
  }

  static bool lessonOpen(int n, {required bool pro}) =>
      pro || n <= freeLessons;
  static bool wordSetOpen(int i, {required bool pro}) =>
      pro || i < freeWordSets;
  static bool msaTopicOpen(int i, {required bool pro}) =>
      pro || i < freeMsaTopics;
}
