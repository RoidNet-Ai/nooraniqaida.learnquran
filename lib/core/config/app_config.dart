/// Unified app configuration. All app-specific metadata and external links
/// live here; nothing is hardcoded elsewhere (RoidNet standards).
class AppConfig {
  static const String appNameEn = 'Noorani Qaida & Quran Reading';
  static const String appNameAr = 'القاعدة النورانية وقراءة القرآن';
  static const String packageName = 'com.roidnet.nooraniqaida.learnquran';

  static String get packageSuffix =>
      packageName.replaceFirst('com.roidnet.', '');

  // Feature flags.
  static const bool supportsHuawei = false;
  static const bool isReligiousApp = true;
  static const bool firebaseEnabled =
      true; // runs only when the build has the config
  static const bool iapEnabled = true; // RevenueCat; inert without an SDK key

  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get ourAppsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';

  // Branding & contacts
  static const String roidnetUrl = 'https://roidnet.com/';
  static const String supportEmail = 'info@roidnet.com';
  static const String developerName = 'RoidNet';

  static const String appStoreId = '';
  static String get appStoreUrl => 'https://apps.apple.com/app/id$appStoreId';
  static String get playStoreUrl =>
      'https://play.google.com/store/apps/details?id=$packageName';

  // Firestore collection for in-app feedback (user decides the shared-DB rules).
  static const String feedbackCollection = 'feedback';

  // Content sources, credited in Settings.
  static const String kfgqpcUrl = 'https://qurancomplex.gov.sa/';
  static const String tanzilUrl = 'https://tanzil.net/';
  static const String audioCdnBase = 'https://verses.quran.com';
  static const String audioCreditUrl = 'https://quran.foundation/';
}
