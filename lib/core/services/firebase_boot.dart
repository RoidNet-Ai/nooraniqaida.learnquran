import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Starts Firebase (Analytics, Crashlytics) when the build carries the
/// google-services config. Without it the app runs normally and every Firebase
/// call is skipped.
class FirebaseBoot {
  static bool ready = false;

  static Future<void> init() async {
    try {
      await Firebase.initializeApp();
      ready = true;
      unawaited(FirebaseAnalytics.instance.logAppOpen());
      if (!kDebugMode) {
        FlutterError.onError =
            FirebaseCrashlytics.instance.recordFlutterFatalError;
        PlatformDispatcher.instance.onError = (e, st) {
          FirebaseCrashlytics.instance.recordError(e, st, fatal: true);
          return true;
        };
      }
    } catch (e) {
      debugPrint('Firebase not configured: $e');
    }
  }
}
