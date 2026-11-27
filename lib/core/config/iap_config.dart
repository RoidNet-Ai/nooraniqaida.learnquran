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

  /// Suggested store product ids (set up later in the stores):
  /// com.roidnet.nooraniqaida.learnquran.monthly / .yearly / .lifetime
  static const String premiumStatusKey = 'is_premium';

  // Free tier: what stays open without Pro.
  static const int freeLessons = 6; // Qaida lessons 1 to 6
  static const int freeVocab = 30; // core word meanings
  static const int freeWordSets = 1; // of the frequent-word sets
  static const Set<int> freeSurahs = {1, 103, 105, 108, 112, 113, 114};
}
