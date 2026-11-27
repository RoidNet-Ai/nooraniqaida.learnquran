# Quran text source candidates (compared with the KFGQPC Hafs 3.0 Word text, 6236 ayahs)

Run with `python3 tool/compare_candidate.py file.json` (see script header). Nothing here changes the app text.

| Candidate | Raw identical ayahs | Result |
|---|---|---|
| api.quran.com/api/v4/quran/verses/qpc_hafs | 2690 | only open-tanween code points differ (6641 positions, same places); after a 1:1 code point map, 38 positions differ: 33 extra tatweel (e.g. 19:79), 2 spaces (e.g. 27:20), 11:41, 35:43, 52:37 |
| thetruetruth/quran-data-kfgqpc hafs/data/hafsData_v18.json (third-party GitHub mirror) | 2690 | identical to the row above (same 38 positions) |
| api.quran.com .../verses/uthmani (Tanzil-based) | 64 | 60717 diff positions, 96 types |
| api.quran.com .../verses/imlaei, uthmani_simple | 21, 1 | different script (imlaei/simple), not Madinah Uthmani |
| thetruetruth hafs-smart v8 | 0 | private-use glyph codes, not comparable as text |
| Tanzil (our file) | 78 | see QURAN_VERIFICATION.md |
