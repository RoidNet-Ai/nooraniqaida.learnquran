# Release prep decisions (6 Dec 2026)

Decisions recorded per the standing rule that app decisions are Instinct's from
competitor research (docs/market_evidence.md). No build or upload without the
user's approval.

## Name, package
- Package (both stores, unchanged): `com.roidnet.nooraniqaida.learnquran`
  (com.roidnet.<keywords>, 2-3 keywords rule).
- Store title EN: `Learn Quran: Noorani Qaida` (26/30). Leads with the
  highest-volume generic keyword ("learn quran"), keeps the niche term
  ("noorani qaida"). Replaces "Noorani Qaida & Quran".
- Store title AR: `القاعدة النورانية: تعلم القرآن` (leads with the term Arabs
  search for this book, per the Arabic-keywords rule).
- Store title TR: `Kuran Öğren: Nurani Kaide` (25/30).
- Store title ID: `Belajar Quran: Noorani Qaida` (28/30).
- On-device short name stays "Noorani Qaida & Quran Reading" (app_config.dart);
  store titles live in fastlane/metadata only.
- Remaining locales (ur, fr, de, es) have no store metadata yet; fill at
  listing time.

## Free / Pro split (grounded in docs/market_evidence.md sections 2, 3, 6)
Competitors are free with ads; QuranStart (1M+, 4.6) wins partly on no ads;
Lafz reviews complain about heavy ads and ask for paid removal; the
subscription path is unproven in this niche and the content is finite.
Decision:
- Free (35% per section, floored, capped at 100 per section; this app has
  no ads at all, so no rewarded unlock): full 114-surah Quran reader and
  alphabet chart as free reference material, Qaida lessons 1-11 of 34,
  32 of 94 core word meanings, the first 10 of 30 frequent-word sets, and
  the first 2 of 7 MSA starter topics.
- Pro (RevenueCat entitlement `pro`, already coded): lessons 6-17, all 94
  core words, all 1,500 frequent word forms, all MSA topics. No ads in
  either tier.
- Products: yearly auto-renewing + lifetime one-time. No monthly: the content
  is finite (34 lessons + word lists), and the unproven-subscription evidence
  does not justify three tiers. Proposed prices: yearly $4.99, lifetime $9.99
  (typical niche range; final prices set at store setup from live competitor
  price points, per the Nov 28 rule that Instinct sets prices).
- Ad load stays light (banner + lesson-completion interstitial only): the
  top complaint against Lafz's app is ad heaviness.

## AdMob - copy-paste values the user creates and sends back
He creates the AdMob apps and ad units and sends the IDs as files named after
the app (his standing rule). Checklist for him:
1. AdMob console -> Apps -> Add app, twice:
   - Android: name `Noorani Qaida` (link Play listing later)
   - iOS: name `Noorani Qaida` (link App Store listing later)
   Each gives an App ID: `ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY`.
2. In each app, create 2 ad units (4 total):
   - `nq_banner_android` (banner), `nq_interstitial_android` (interstitial)
   - `nq_banner_ios` (banner), `nq_interstitial_ios` (interstitial)
   Each gives a unit ID: `ca-app-pub-XXXXXXXXXXXXXXXX/ZZZZZZZZZZ`.
3. Send the 2 app IDs + 4 unit IDs.
Where they land (we do this part):
- 4 unit IDs -> `lib/core/config/ad_config.dart` (`_bannerAndroid`,
  `_interstitialAndroid`, `_bannerIos`, `_interstitialIos`).
- Android app ID -> `android/app/src/main/AndroidManifest.xml` meta-data
  `com.google.android.gms.ads.APPLICATION_ID`.
- iOS app ID -> `ios/Runner/Info.plist` `GADApplicationIdentifier`
  (+ AdMob's SKAdNetworkItems list).
Until the IDs exist, release builds run with ads off by design.

## Firebase scope (per the Nov 30 firebase-scope decision)
The flagship is an important app, so it keeps Firebase: Analytics and
Crashlytics only - no sync, auth or push. (Firebase was removed 30 Nov in the
mass cleanup before this app was designated flagship.)
- Project: `roidnet-ai` (the only one of his four with IAM access; ~22/30
  registrations used, so room for both platforms).
- Action for him: register `com.roidnet.nooraniqaida.learnquran` (Android) and
  the same bundle id (iOS) in the Firebase console, then send
  `google-services.json` and `GoogleService-Info.plist`.
- We then re-add firebase_core + analytics + crashlytics with a guarded init
  (app stays buildable without the files).

## Still his calls before upload
Release build (Codemagic or local), signing secrets, store uploads.

## Audio terms (verified 6 Dec 2026)
Ayah recitation streams from verses.quran.com. Source checked:
api-docs.quran.foundation/legal/developer-terms/ (updated 2026-11-20).
- Direct audio URLs (verses.quran.com named explicitly) are Quran Foundation
  Content even without an API account; streaming them in an app is covered.
- Monetization is allowed: paid app, subscriptions, IAP, ads, freemium - the
  content itself must not be sold or redistributed as data.
- Required: credit Quran Foundation and the reciter (done in Settings
  credits, all 8 locales). No rehosting; no bundling audio in the app build.
- Offline: end-user-requested downloads may stay on device (conditions a-d in
  the terms); server copies max 1 week. We stream only, no download feature.
