# Noorani Qaida & Quran Reading (work in progress)

Flutter app: Noorani Qaida (17 lessons), Arabic alphabet, frequent Quranic words, surah reading drills. UI planned in 8 languages (EN, UR, AR, TR, ID, FR, DE, ES).

**Status: WIP, does not build yet.** Data layer, curriculum, store, quiz and lesson screens are written. Still missing: l10n strings (8 languages), remaining screens, app/main rewrite from the zakat template. Do not run release workflows.

## Data and licences
- Quran text: Tanzil Uthmani, verbatim, CC BY 3.0 (https://tanzil.net/docs/text_license). Credit must stay in the app.
- Recitation: streamed from the Islamic Network CDN (https://alquran.cloud/terms-and-conditions), not bundled.
- Word frequency: computed from the Tanzil text. No Quranic Arabic Corpus data (GPL / non-commercial).
- Translations: not used. Word glosses in assets/data/vocab.json are drafts needing native and religious review.
- Font: Amiri Quran (OFL).
