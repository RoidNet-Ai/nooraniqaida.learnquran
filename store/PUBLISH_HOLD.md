# Publish status (updated 2026-12-12)

The religious review of the Quran text, the Qaida lessons and the word glosses
was completed by Muhammad on 2026-12-12. The publish hold is lifted and the
Warsh/Qalun/Duri/Susi text hashes are signed off in
`docs/quran_verification.json`, so `tool/quran_gate.py` passes.

Store submission still waits for Muhammad to test the APK and give the
explicit go-ahead to upload and submit.

## Quran Foundation terms (checked 2026-12-07, https://api-docs.quran.com/legal/developer-terms/, last updated 2026-11-20)
- Allowed: apps with ads, subscriptions, in-app purchases and freemium, if the content is shown only inside the app and is not sold, sublicensed or redistributed.
- Audio from verses.quran.com is Quran Foundation Content: credit Quran Foundation and the reciter (done in Settings, Credits), do not rehost, keep downloaded files no longer than 1 week unless the offline-download conditions are met. This app only streams and stores nothing.
- Quran text in the app is quran.ws Quran Text (hafs.json, CC BY 4.0), the King Fahd Complex Hafs 3.0 mushaf, shipped unmodified as assets/data/quran_ws_hafs.json (owner approved 6 Dec 2026). Tanzil (CC BY 3.0) is only the fallback text and the word-list source. Neither comes from Quran Foundation.

## Data Safety decision (2026-12-12)
Recitation audio streams from third-party hosts (verses.quran.com,
cdn.mp3quran.net), which receive the device IP address and the requested file
path. `store/data_safety.csv` now declares Device or other IDs as collected
and shared for app functionality (conservative: host log retention is outside
our control, so it is not claimed as ephemeral), plus the RevenueCat
purchase identifiers the IAP SDK transmits. No advertising, analytics or
tracking data is declared because none exists in this app.
