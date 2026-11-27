# Firestore config/app_control: content for this app (NOT written to Firestore)

The shared document `config/app_control` in project `roidnet-ai` is read by AppUpdateService
(lib/core/services/app_update_service.dart). Nothing was created or edited there. Add this
map under the package key when the app is about to ship (the user decides when):

```
com_roidnet_nooraniqaida_learnquran: {
  android: { latest_version: "1.0.0", min_version: "1.0.0", force_update: false,
             store_url_android: "https://play.google.com/store/apps/details?id=com.roidnet.nooraniqaida.learnquran" },
  ios:     { latest_version: "1.0.0", min_version: "1.0.0", force_update: false,
             store_url_ios: "" }   // fill after the App Store id exists
}
```

Optional text fields: update_title_en/ar, update_msg_en/ar. The service shows the dialog only
when the installed version is lower than latest_version; Android forced updates try Play in-app
update first. Without Firebase config in the build the check is skipped.
