import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/services/ad_service.dart';
import 'core/services/purchase_service.dart';
import 'core/store/app_store.dart';
import 'data/quran_repo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final opens = (prefs.getInt('open_count') ?? 0) + 1;
  await prefs.setInt('open_count', opens);
  if (opens == 2) {
    // Review prompt on the 2nd open (RoidNet checklist), a few seconds after launch.
    Future.delayed(const Duration(seconds: 3), () async {
      final r = InAppReview.instance;
      if (await r.isAvailable()) await r.requestReview();
    });
  }
  await QuranRepo.instance.load();
  await PurchaseService.init(); // cached entitlement first, then RevenueCat
  unawaited(AdService.init());
  ErrorWidget.builder = (details) => _BuildErrorCard(details);
  runApp(
    ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: const NooraniApp(),
    ),
  );
}

/// Replaces Flutter's grey box so a build failure shows its own cause and the
/// first frames of the stack instead of hiding the exception behind a blank
/// screen. Shipped on purpose: it turns the next grey screen into a report.
class _BuildErrorCard extends StatelessWidget {
  const _BuildErrorCard(this.details);
  final FlutterErrorDetails details;

  @override
  Widget build(BuildContext context) {
    final stack = details.stack?.toString().split('\n').take(6).join('\n') ?? '';
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        color: const Color(0xFFFDF3E7),
        alignment: Alignment.topLeft,
        padding: const EdgeInsets.fromLTRB(14, 40, 14, 14),
        child: SingleChildScrollView(
          child: Text(
            'Build error\n\n${details.exceptionAsString()}\n\n$stack',
            style: const TextStyle(
              fontSize: 12,
              height: 1.35,
              color: Color(0xFF7A1F1F),
            ),
          ),
        ),
      ),
    );
  }
}
