-keep class io.flutter.** { *; }
-dontwarn io.flutter.**
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod
-dontwarn com.google.android.play.core.**
-keepclassmembers enum * { *; }

# WorkManager + Room: WorkDatabase_Impl is instantiated via reflection
# (stripped by R8 otherwise; AdMob SDK pulls in androidx.work).
-keep class androidx.work.** { *; }
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keepclasseswithmembernames class * { @androidx.room.* <methods>; }
-dontwarn androidx.work.**
-dontwarn androidx.room.**

# Advertising ID library excluded (no ads/tracking); RevenueCat references
# it optionally, so missing-class warnings are expected and safe.
-dontwarn com.google.android.gms.ads.identifier.**

# No ads/tracking: RevenueCat's GoogleDeviceIdentifiersFetcher contains the
# AD_ID permission string and Play flags the binary for it. The app never
# uses advertising ID, so strip the fetcher call (returns null GAID).
-assumenosideeffects class com.revenuecat.purchases.google.attribution.GoogleDeviceIdentifiersFetcher {
    *** getAdvertisingID(...);
}
