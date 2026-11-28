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
