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

  static const String appStoreId =
      '6844227403'; // Verified via ASC dry-run 2026-12-12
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

  // Standard RoidNet settings/contact config (skills: roidnet-standards)
  static String get iqraUrl =>
      'https://roidnet.com/links/iqra.html?utm_source=$packageSuffix';
  static String get whatsappChannelUrl =>
      'https://roidnet.com/l/wa-channel/?utm_source=$packageSuffix';
  static const String whatsappNumber = '+963933025098';
  static const String contactPhone = '+963 933 025 098';
  static String getWhatsappUrl(String languageCode) {
    final isArabic = languageCode == 'ar';
    final appName = isArabic ? appNameAr : appNameEn;
    final message = isArabic
        ? 'السلام عليكم، أنا قادم من تطبيق ($appName) وأرغب في الاستفسار عن خدمات تطوير التطبيقات مخصصة.'
        : 'Hello, I am coming from ($appName) app and I want to inquire about custom app development services.';
    return 'https://wa.me/${whatsappNumber.replaceAll('+', '').replaceAll(' ', '')}?text=${Uri.encodeComponent(message)}';
  }
}
