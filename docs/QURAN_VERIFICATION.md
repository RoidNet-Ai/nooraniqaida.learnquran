# Quran text verification

App text: Tanzil Uthmani v1.1 (`assets/data/quran_uthmani.txt`, CC BY 3.0, unchanged).
Reference: King Fahd Complex (KFGQPC) Hafs 3.0 Word document, from the official page
https://qurancomplex.gov.sa/fonts/hafs (zip SHA-256 matches the published value).
The KFGQPC page says the Madinah mushaf calligrapher is Sheikh Othman Taha.
The KFGQPC text is not stored in this repo (site shows "all rights reserved", no open licence found).

Result (`tool/compare_kfgqpc.py`, details in `quran_verification.json`): all 6236 ayahs and the
ayah numbering match; no letter is added or missing except the items below.
Release is blocked (`tool/quran_gate.py`) until the user signs off the record for this exact file.
