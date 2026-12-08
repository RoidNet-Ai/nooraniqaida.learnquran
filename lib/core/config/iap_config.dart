/// In-app purchases through RevenueCat. Nothing is created in the stores or in
/// RevenueCat by this code: product ids, entitlements and offerings are set up
/// later in the dashboards and read at runtime.
///
/// API keys are public SDK keys passed at build time:
///   --dart-define=RC_ANDROID_KEY=goog_xxx --dart-define=RC_IOS_KEY=appl_xxx
/// With no key the app runs normally with everything unlocked, because no
/// purchase could work.
class IAPConfig {
  static const String rcAndroidKey = String.fromEnvironment('RC_ANDROID_KEY');
  static const String rcIosKey = String.fromEnvironment('RC_IOS_KEY');

  /// RevenueCat entitlement that unlocks all lessons and removes ads.
  static const String entitlementPro = 'pro';

  /// Store product ids are not hardcoded; packages come from the RevenueCat
  /// offering. Android yearly id is nq.pro_yearly (Play id limit is 40 chars).
  /// Planned ids: nq.pro_yearly, lifetime one-time purchase.
  /// No monthly plan (decision 6 Dec, docs/release_prep.md: finite content).
  /// The paywall still renders a monthly package if an offering ever has one.
  static const String premiumStatusKey = 'is_premium';

  // Free tier: what stays open without Pro.
  static const int freeLessons = 8; // Qaida lessons 1 to 8
  static const int freeVocab = 30; // core word meanings
  static const int freeWordSets = 10; // of the frequent-word sets
  // The whole Quran reader is free (with ads), so no surah is locked.
}
