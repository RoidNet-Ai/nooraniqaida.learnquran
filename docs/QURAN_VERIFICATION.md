# Quran text verification

App text: Tanzil Uthmani v1.1 (`assets/data/quran_uthmani.txt`, CC BY 3.0, unchanged).
Reference: King Fahd Complex (KFGQPC) Hafs 3.0 Word document, from the official page
https://qurancomplex.gov.sa/fonts/hafs (zip SHA-256 matches the published value).
The KFGQPC page says the Madinah mushaf calligrapher is Sheikh Othman Taha.
The KFGQPC text is not stored in this repo (site shows "all rights reserved", no open licence found).

Result (`tool/compare_kfgqpc.py`, details in `quran_verification.json`): all 6236 ayahs and the
ayah numbering match; no letter is added or missing except the items below.
Release is blocked (`tool/quran_gate.py`) until the user signs off the record for this exact file.


## Update 28 Nov 2026: the reader now uses the King Fahd Complex text

Decision (user, relayed 9:44 AM): use the Complex Hafs text, reading its published terms as allowing use in software. No permission email.

- `assets/data/quran_kfgqpc.txt` is the Hafs 3.0 document text, not converted. Only layout is removed (surah title lines, ayah-end signs). Source zip SHA-256 `db6329e4...5f95c29` matches the value published on https://qurancomplex.gov.sa/fonts/hafs.
- `python3 tool/kfgqpc.py verify` re-reads the source document with two independent parsers (XML and regex), requires them to agree, and requires the asset to equal them ayah by ayah: 6236 ayahs, official count per surah, bismillah prefix of ayah 1 checked. Result: OK.
- One anomaly in the source document: the bismillah prefix in ayah 1 of surahs 95 and 97 has an extra shadda on the ba. The app never shows that copy (it drops the first 4 words and shows surah 1's bismillah as the header). Reported, not changed.
- Rendering needs the Complex's own font (its mark encoding differs from Tanzil's). `assets/fonts/kfgqpc/KFGQPC-Hafs-V30.ttf` is the unmodified file from the same zip (hash pinned in a test). All 73 characters used in the text have a glyph in it. See `docs/quran_render_check_kf_vs_tanzil.png` (rendered with Pillow, not the app): KF line above, Tanzil line below, for ayahs that differ.
- Font licence: the file carries its own end-user licence text (copied to `assets/fonts/kfgqpc/LICENSE.txt`). It says free use, copy and distribution, but the font may not be sold, modified, altered or reverse engineered. The app does not modify it. Whether shipping it inside an app with in-app purchases fits "cannot be sold" is a reading the user must accept; the text file itself carries no licence text.
- Tanzil stays in the app as the fallback (used if the Complex file fails its size check) and for word lists and frequency counts. The old comparison (`quran_verification.json`) is unchanged and its sign-off stays `approved=false`. The release gate is closed until the user signs off.
- Not verified: the page https://qurancomplex.gov.sa/fonts/hafs shows no licence text in what I could read; the terms the user relies on are on /mushaf-printing and cover the vector copy. No device run of the new reader.

## Update 6 Dec 2026: quran.ws approved as the text source; gate cleared

Decision (user, 6 Dec 2026 17:32 +03): quran.ws Quran Text (hafs.json) is the
approved Quran text source for all RoidNet Quran apps.

What quran.ws is: https://github.com/quran-ws/quran-text, package
@quran.ws/text, data/mushaf/hafs.json. License CC BY 4.0 with attribution
waived for use inside a product; its LICENSE reproduces the King Fahd
Complex's published usage statement in full (the Complex presents a complete
free digital copy of Mus'haf al-Madinah for use in websites and software).
The dataset is measured from the Complex's own UthmanicHafs-v-3.0.zip - the
same package this app's text was extracted from.

Verification (tool/quran_ws.py, pinned hafs.json SHA-256
ceae055b6c9a46be1a5caaab0b2c365e5d4f78de771bd4718cb3f506b8d7a419):
the app asset assets/data/quran_kfgqpc.txt is word-for-word identical to
quran.ws hafs.json - 77,432 words, 0 mismatched positions (marks stripped,
because quran.ws stores marks in a separate layer). Marks-level accuracy is
covered by tool/kfgqpc.py against the Complex's own hafs-3.0.zip document
(two independent parsers, 6236 ayahs, SHA-256 checked against the hash the
Complex publishes).

Gate: docs/quran_verification.json signoff.approved = true for the exact
file hashes above; tool/quran_gate.py passes. Publishing (store upload,
release build) still requires the user's explicit go-ahead.

Credits: the in-app credits (creditsKf, 8 languages) now name quran.ws
Quran Text (CC BY 4.0) as the verified redistribution alongside the King
Fahd Complex.

## Update 10 Dec 2026: the reader now ships the approved file itself

The app no longer reads the text from an extraction of the Complex's document.
`assets/data/quran_ws_hafs.json` is the byte-identical quran.ws file
`data/mushaf/hafs.json` at commit `c3b19838f0c46adc09be0b6a2c7db337052993a5`
(7 Dec 2026), SHA-256
`ceae055b6c9a46be1a5caaab0b2c365e5d4f78de771bd4718cb3f506b8d7a419`, which is
the value the publisher's own `data/manifest.json` lists for that path. Nothing
in the file is edited, re-encoded or reordered.

The reader re-attaches the signs the way the file says to: `marks` addresses
words by position, an "after" sign is appended to its word with no space, and
the "before" sign (۞) is written before the word, separated by a space. Rendered
that way, all 6236 ayah strings are character-identical to
`assets/data/quran_kfgqpc.txt` after the app's bismillah strip: 0 differences
out of 6236, checked with a python renderer and again by
`test/quran_source_test.dart` inside the app.

Fallback order in the reader: the approved file, then the extracted King Fahd
Complex text, then Tanzil. `tool/quran_gate.py` now also fails if the shipped
file is missing or is not the approved hash.

## Update 10 Dec 2026: four more riwayat, text and fonts

The reader can now show Warsh, ad-Duri, Qalun and al-Susi beside Hafs. Each one
is the byte-identical quran.ws file at the same commit `c3b1983`, and each hash
is recorded in `quran_verification.json` under `riwayat`:

| riwayah | file | SHA-256 | ayahs | counting |
| --- | --- | --- | --- | --- |
| Warsh | `quran_ws_warsh.json` | `4304dfe9...f2bccd7` | 6214 | madani-last |
| Qalun | `quran_ws_qalun.json` | `e80d4523...1184f48f1` | 6214 | madani-last |
| ad-Duri | `quran_ws_duri.json` | `4b70645b...11e9afcb` | 6217 | madani-first |
| al-Susi | `quran_ws_susi.json` | `dd11ebdb...61042745` | 6218 | madani-first |

Their ayah counts differ from Hafs because the counting system differs, so the
reader takes the count per surah from the selected riwayah's own file and the
surah list shows that count.

Fonts: the Hafs font has no glyphs for the Warsh, Qalun, ad-Duri and al-Susi
codepoints (U+0870 to U+0888, U+08C9 and others: 11 missing for Warsh, 9 for
Qalun, 8 for al-Susi, 1 for ad-Duri). Each of those releases ships its own font
in the same quran.ws `sources/kfgqpc` zip, and the app now ships those four
fonts with their licence text and uses the matching one per riwayah. Glyph
coverage checked for every character of each text: 0 missing.

No surah-opening bismillah is printed for the four new riwayat: in their
counting it is not part of ayah 1, and their files do not carry its text.

Audio: one MP3 per surah from mp3quran.net (surah-level, not ayah-level), under
their published permission. The play button in the reader streams the selected
surah.

`tool/quran_gate.py` now also fails until the user signs each of the four new
hashes (`signoff.approved_for_<key>_sha256`) and checks every shipped file and
font against its recorded hash. It currently fails on Warsh, as intended.
