import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/services/ad_service.dart';
import 'core/services/firebase_boot.dart';
import 'core/services/purchase_service.dart';
import 'core/store/app_store.dart';
import 'data/quran_repo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseBoot.init();
  final prefs = await SharedPreferences.getInstance();
  final opens = (prefs.getInt('open_count') ?? 0) + 1;
  await prefs.setInt('open_count', opens);
  if (opens == 5) {
    // Review prompt on the 5th open, a few seconds after launch.
    Future.delayed(const Duration(seconds: 3), () async {
      final r = InAppReview.instance;
      if (await r.isAvailable()) await r.requestReview();
    });
  }
  await QuranRepo.instance.load();
  await PurchaseService.init(); // cached entitlement first, then RevenueCat
  unawaited(AdService.init());
  runApp(
    ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: const NooraniApp(),
    ),
  );
}
