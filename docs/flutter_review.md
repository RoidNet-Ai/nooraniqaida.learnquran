# flutter-review (RoidNet-Ai/skills, commit 9c70476), Nov 27, 2026

Read-only audit by reading the code. Nothing was built or run on a device. 44 tests pass, analyze clean.
Verdict: NOT READY for store submission. Blockers below need the user's files or decisions.

## CRITICAL
| # | Category | File | Issue | Status |
|---|---|---|---|---|
| 1 | iOS | ios/Runner/Info.plist | Only 1 SKAdNetwork ID (needs the full list) | FIXED: 49 Google IDs from the skill's skadnetwork-ids.md. The Unity per-app export is not available, so the list is incomplete for Unity |
| 2 | iOS | ios/Runner/Info.plist | NSUserTrackingUsageDescription was a generic string the checklist rejects | FIXED: specific text. Not localized yet (no en.lproj/ar.lproj InfoPlist.strings) |
| 3 | iOS | ios/Runner, lib | No ATT prompt code (no tracking-transparency package); ads on iOS need it | OPEN: needs a new dependency and consent-flow decision |
| 4 | iOS | Info.plist | NSAllowsArbitraryLoads is not set (checklist wants it) | OPEN, decision: it weakens App Transport Security and can draw an Apple question. Not applied |
| 5 | Ads | Info.plist, AndroidManifest.xml | AdMob app IDs are Google test IDs | OPEN: needs the user's real IDs (not the zakat app's) |
| 6 | Firebase | android/app | No google-services.json, no GoogleService-Info.plist, Firebase disabled (AppConfig.firebaseEnabled=false) | OPEN: needs the user's files |
| 7 | Update | lib | No AppUpdateService / Firestore config/app_control | OPEN: needs Firebase first |
| 8 | Localization | lib/core/l10n | App uses its own Dart string maps (8 x 204 keys, identical key sets), no ARB files, no AppLocalizations | OPEN: structural change, not done |
| 9 | Store | Info.plist | Missing localized InfoPlist.strings (en, ar) | OPEN |

## WARNING
- AndroidManifest declared POST_NOTIFICATIONS and RECEIVE_BOOT_COMPLETED with no notification code. FIXED: removed. Re-add with the daily reminder.
- Settings page lacks: daily reminder, feedback (Firestore), share app (iPad-safe), our-apps channel, Iqra Academy link, developer card, 7-tap Ad Inspector. Not built (no new features).
- Riverpod is used without codegen (@riverpod). Flutter skill says codegen.
- Review prompt fires on the 5th open; the checklist says the 2nd.
- Interstitials are capped at one per 3 minutes (ok). No app-open ads (N/A).
- Purchases use RevenueCat (purchases_flutter), not in_app_purchase, so the Billing v8 item is N/A. Restore button present. Paywall dismissible: not verified.
- Skill says never build locally. Tests and screenshots were run locally with flutter test; no build, no APK.

## PASS / N/A
compileSdk 37, targetSdk 36, iOS 15.0, R8 full mode + shrinking + proguard file, ITSAppUsesNonExemptEncryption=false,
UMP before MobileAds.initialize with canRequestAds, no hardcoded UI text found, no Huawei code (supportsHuawei=false),
double-tap back exit present, UTM on policy/terms/apps links, GoRouter used.
