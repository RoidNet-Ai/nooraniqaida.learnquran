# Noorani Qaida & Quran Reading

Flutter app (working name): Noorani Qaida in 17 lessons, Arabic letters, frequent Quranic words, and a surah reader with per-ayah audio. UI in 9 languages in code (lib/core/l10n/strings.dart supportedLangCodes: EN, UR, AR, TR, ID, FR, DE, ES, BN; BN is a draft awaiting native and religious review and is not claimed in store text, though it appears in the in-app language picker); store listings (Play and App Store) for EN, AR, TR, ID only, where keyword evidence shows Quran-learning demand (DE, FR, UR listings are written but kept in store/excluded; Spanish has no evidence yet).

## Status
Analyze and tests pass locally. Not published. The package id, app name and price tiers are working names.
Added as draft: Arabic starter (46 everyday MSA words in 6 topics, tool/msa_src.py, needs native review). Missing: Qaida recorded audio (see below), Quran Foundation word-by-word data, store graphics, translations of the store text, review of the word glosses by a native and religious reviewer.

## Build
- RevenueCat keys: `--dart-define=RC_ANDROID_KEY=... --dart-define=RC_IOS_KEY=...` (entitlement `pro`). Without a key everything is unlocked.
- AdMob ids go in `lib/core/config/ad_config.dart`. Until they are set, release builds do not request ads (AdConfig.enabled). Never reuse another app's ids.
- Signing keys and store upload are the owner's. `android_release.yml` is the template release workflow; do not run it before the owner confirms.

## Data and licences
- Quran text: Tanzil Uthmani, verbatim, CC BY 3.0 (https://tanzil.net/docs/text_license). Credit stays in the app.
- Recitation: streamed from the Quran Foundation audio host (https://verses.quran.com), not bundled. Terms https://api-docs.quran.com/legal/developer-terms/ (last updated 2026-11-20) allow apps with ads and in-app purchases; credit Quran Foundation and the reciter; no rehosting. `AudioService` is the single place that builds audio URLs.
- Word frequency: counted by `tool/gen_data.py` from the Tanzil text. No Quranic Arabic Corpus data (GPL, non-commercial).
- Translations: not used (Tanzil translations are non-commercial).
- Word glosses (`assets/data/vocab.json`): own drafts, need review.
- Font: Amiri Quran (OFL).
- Strings: edit `tool/s*.py`, then run `python3 tool/strings.py` (generates `lib/core/l10n/strings_*.dart`).

- Quran text in the reader: King Fahd Complex Hafs 3.0 (`assets/data/quran_kfgqpc.txt`, unmodified, with its own font). Check with `python3 tool/kfgqpc.py verify`. Tanzil stays as fallback and for word lists. Gate unchanged (closed).

## RevenueCat keys
Public RevenueCat SDK keys (not secrets) are in `revenuecat.dart_defines.json`. Build with `flutter build ... --dart-define-from-file=revenuecat.dart_defines.json`; the code reads `RC_IOS_KEY` / `RC_ANDROID_KEY` via `String.fromEnvironment`. For CI, pass the same two values as dart-defines.
