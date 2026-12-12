# Store declarations for an app that shows no advertising and does no tracking

Written 10 December 2026, after the owner's 9 Dec decision that Noorani has no
ads, for good. The advertising SDK is gone from the build: `google_mobile_ads` and
`app_tracking_transparency` are removed from `pubspec.yaml`, `AdService`,
`AdConfig` and the banner widget are deleted, and the Android manifest no longer
declares `com.google.android.gms.permission.AD_ID` or the AdMob application id.
`Info.plist` no longer carries `NSUserTrackingUsageDescription`,
`GADApplicationIdentifier` or the SKAdNetwork list.

## Google Play data safety

- Does your app collect or share any of the required user data types? **Yes,
  narrowly** (decision 2026-12-12): Device or other IDs (the IP address the
  audio hosts receive, and the anonymous RevenueCat app-user/device
  identifiers), User IDs and Purchase history (RevenueCat IAP validation).
  All for app functionality only. There is no analytics, no crash reporter,
  no ad SDK and no account. Settings and progress live in the device's own
  storage.
- Is all user data encrypted in transit? **Not applicable**, because no user
  data is collected or transmitted. Purchases are handled by Google Play Billing
  under Google's own terms; the app never sees card data.
- Do you share any user data with third parties? **No user data is shared.**
- Data types to tick: **Device or other IDs** (collected and shared, app
  functionality, not ephemeral), **User IDs** and **Purchase history**
  (collected via RevenueCat, app functionality).
- Purchases: the app offers in-app purchases through Google Play. Play handles
  the transaction, and the app stores only a local flag for what was bought. On
  Play this is not reported as collected data because it never leaves the
  device.
- Delete-data request: nothing to delete, since nothing is stored off device.

Two network facts that are not "collection" but belong in the listing's privacy
policy: recitation audio streams from `verses.quran.com` (Quran Foundation) and
`cdn.mp3quran.net` (mp3quran), so those hosts see the device IP address and the
file requested, as any audio host does. No identifier is sent with the request.

## App Store Connect, App Privacy

- Data used to track you: **none.** ATT is no longer requested and the tracking
  description is removed from `Info.plist`.
- Data linked to you: **none.**
- Data not linked to you: **none.**
- Third-party advertising and analytics: **no.**
- The previous answers on the dashboard (Device ID, Coarse Location, Advertising
  Data, Product Interaction, Tracking Yes) describe an app that no longer
  exists and must be replaced with the above.

## Privacy policy text to publish

The live page is https://roidnet.com/links/app-privacy.html, which is not in this
repo. Replace the advertising and tracking paragraphs with these, and keep the
rest.

English:

> Noorani shows no advertising and does not track you. It has no analytics, no
> advertising identifier, no account and no sign-in, and it does not collect or
> share personal data. What you do in the app (which lessons you finished, which
> ayahs you marked as read, your settings) is stored only on your device and is
> removed when you uninstall the app. In-app purchases are handled by Google
> Play or the App Store; the app never sees your payment details. Recitation
> audio is streamed, not downloaded, so the audio hosts (Quran Foundation at
> verses.quran.com and mp3quran at cdn.mp3quran.net) receive your device's IP
> address and the file you requested, as any website does. The Quran text is
> bundled in the app and works without a connection.

Arabic:

> تطبيق نوراني لا يعرض إعلانات ولا يتتبعك. لا يحتوي على أدوات تحليل ولا معرّف
> إعلاني ولا حساب ولا تسجيل دخول، ولا يجمع بيانات شخصية ولا يشاركها. ما تفعله في
> التطبيق (الدروس التي أكملتها، الآيات التي علّمتها كمقروءة، إعداداتك) يُخزَّن على
> جهازك وحده ويُحذف عند إزالة التطبيق. المشتريات داخل التطبيق يتولاها Google Play
> أو App Store، ولا يطّلع التطبيق على بيانات الدفع. التلاوة تُبثّ ولا تُنزَّل، لذا
> تتلقى جهات استضافة الصوت (مؤسسة القرآن على verses.quran.com وmp3quran على
> cdn.mp3quran.net) عنوان IP لجهازك والملف المطلوب، كما يفعل أي موقع. نص القرآن
> مضمَّن في التطبيق ويعمل دون اتصال.

## Also to correct on the dashboard

`store/data_safety.csv` now carries the answers above (2026-12-12) and can be
imported in Play Console. It previously held a shared profile declaring
analytics/advertising data this app does not have.
