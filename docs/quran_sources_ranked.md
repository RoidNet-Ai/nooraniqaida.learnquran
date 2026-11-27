# Quran text, recitation and translation sources, ranked (Nov 27 2026)

Status: research only. The release gate stays closed (`docs/quran_verification.json`, signoff.approved=false). Nothing here changes the app text. The user said he knows of roughly a hundred sources; I could not find a "hundred" separate bodies, but the catalogues below (QUL alone lists 198 translations, 22 word-by-word sets, 131 audio sets) hold that many resources. Pages marked **opened** were fetched in full on Nov 27 2026; **not found** means the page I tried had no usable text; **not verified** means I did not read the terms.

Fit means: fit for this app (exact Madinah Hafs text, per-ayah audio, no bundled translations).

## A. Arabic text

| Rank | Source | Authenticity body | Licence | Fit |
|---|---|---|---|---|
| 1 | King Fahd Complex (KFGQPC) Hafs 3.0 word document, qurancomplex.gov.sa | The official printer of the Madinah mushaf (calligrapher Sheikh Othman Taha). Highest authenticity. | All rights reserved, no open licence found (see QURAN_VERIFICATION.md). Written permission needed. Request is the user's to send. | Best once permission exists. Today only used as the comparison reference, not stored in the repo. |
| 2 | Tanzil Quran text, https://tanzil.net/docs/text_license (**opened**) | Tanzil Project, "carefully produced, highly verified and continuously monitored by a group of specialists" (their words). A volunteer project, not a state body. | Creative Commons Attribution 3.0. Verbatim copies only, changing it is not allowed; name Tanzil Project and link tanzil.net; keep the notice in all files. | In use. Legal to ship with the notice. Differs from KFGQPC in encoding/marks (see docs/quran_source_candidates.md), so the gate stays closed until the user decides. |
| 3 | QUL, Quranic Universal Library, https://qul.tarteel.ai/ (**opened**) | Run by Tarteel; curated and audited datasets, includes mushaf layouts that render the pages like the printed mushaf. | Site code is MIT (https://github.com/TarteelAI/quranic-universal-library, **opened**). Licence of each dataset differs per resource: **not verified**. | Possible route to KFGQPC-derived text and Madinah page layouts if a resource's licence allows. Needs reading each resource page. |
| 4 | Quran.com / Quran Foundation API, https://api-docs.quran.foundation/ (**opened**) | Quran Foundation. | Requires a developer account and says to follow content and usage requirements including attribution and source rights; exact terms **not verified**. Frontend repo is MIT (https://github.com/quran/quran.com-frontend-next, **opened**). | Its qpc_hafs text differs from KFGQPC at 38 positions after a code point map (candidates doc). No account created. |
| 5 | King Saud University e-mushaf, https://quran.ksu.edu.sa/ (**opened**) | A university project; reads from images of the Madinah mushaf pages, 17 languages, 7 tafsirs. | Not found on the page. | Reference and verification aid, not a text download I could confirm. |

## B. Recitation (audio)

| Rank | Source | Body | Licence | Fit |
|---|---|---|---|---|
| 1 | Quran Foundation audio hosts (verses.quran.com, quranicaudio.com, audio.qurancdn.com), **current in the app since 27 Nov 2026** | Quran Foundation | Terms opened in full: https://api-docs.quran.com/legal/developer-terms/ (last updated 2026-11-20). Quoted: "A Developer may charge for an Application, offer subscriptions or in-app purchases, display advertising" (as seen in search excerpt); "Direct audio URLs. Recordings streamed or downloaded directly from Quran Foundation audio hosts, including quranicaudio.com ... verses.quran.com ... are Quran Foundation Content under these Terms ... Credit Quran Foundation and the reciter ... and do not rehost them." Not permitted: selling or redistributing content as a dataset or package. Offline downloads only on the user's request, private storage, credit both. **Not verified:** whether streaming direct URLs needs a Developer Console account (the page requires one only for caching fonts and Mushaf images). | Clear commercial permission in the source's own terms. Four reciters wired: Alafasy, Sudais, Minshawi (Murattal), Abdul Basit (Murattal); URL checks returned HTTP 200 for each. |
| (replaced) | Islamic Network CDN via alquran.cloud | AlQuran Cloud | Not clearly commercial-safe (see its terms https://alquran.cloud/terms-and-conditions): removed from the app. | Replaced. |
| 2 | EveryAyah, https://everyayah.com/recitations_ayat.html (**opened**) | Lists dozens of reciters (Husary, Minshawi, Sudais, Basfar and others) with per-ayah files | No licence text on the pages I read: **not verified** | Good per-ayah structure. |
| 3 | QuranicAudio, https://quranicaudio.com/ (**opened**) | Surah-level recitations by known reciters (Afasy, Minshawi and others) | **Not verified** | Surah files, not per ayah. |
| 4 | QUL audio, https://qul.tarteel.ai/ (**opened**): 73 unsegmented and 58 segmented sets with word timestamps | Tarteel | Per-resource, **not verified** | Useful if word highlighting is wanted later. |

## C. Translations (not bundled in this app, per the user's rule)

| Rank | Source | Body | Licence | Fit |
|---|---|---|---|---|
| 1 | Encyclopedia of the Noble Quran, https://quranenc.com/en/home (**opened**) | Rowwad Translation Center with Rabwah Dawah Association and IslamHouse.com; Noor International Center; Hilali and Khan; 80+ languages, plus Arabic tafsir (Al-Muyassar and Al-Mukhtasar) | Page says translations can be downloaded and re-published subject to its Terms and Policies. The terms text itself **not verified**. | Most open-looking of the translation sources. |
| 2 | Tanzil translations, https://tanzil.net/trans/ (**opened**) | Tanzil Project; disclaims accuracy and authenticity itself | Non-commercial use only; otherwise permission from translator or publisher; link back required when more than three are used | Not usable in an app with ads or IAP without permission. |
| 3 | QUL translations (198 ayah-by-ayah, 22 word-by-word) | Tarteel | Per-resource, **not verified** | Check each one. |

## D. Word by word and grammar

| Source | Licence | Note |
|---|---|---|
| Quranic Arabic Corpus, https://corpus.quran.com/ (**opened**) | GNU GPL (https://corpus.quran.com/license.jsp, **opened**). Data download needs a contact email in a form. | I used it only to check our English glosses (docs/gloss_check_corpus.md). Copying its data would pull GPL terms into the app. |

## E. Hadith (for any story that quotes the Prophet)

| Source | Note |
|---|---|
| Sunnah.com, https://sunnah.com/ and https://sunnah.com/about (**opened**) | Hadith collections with references; any hadith used in the app must be cited by collection and number. Licence for reuse **not verified**. |

## What this means for the gate
- Legal today: Tanzil text with notice and link (CC BY 3.0, verbatim).
- Most authoritative: KFGQPC. Needs the user's permission request.
- Next step I can take if told to: read the licence of each QUL resource that carries KFGQPC-derived text, and ask Islamic Network about commercial use of the recitations, and read the EveryAyah terms by contact page. No accounts were created and nothing was downloaded for this list.
