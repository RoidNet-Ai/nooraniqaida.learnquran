// Android back on onboarding: one screen back, then "press back again to
// exit" (a second press within 2 s exits).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:noorani_qaida/core/store/app_store.dart';
import 'package:noorani_qaida/features/onboarding/onboarding_page.dart';
import 'package:noorani_qaida/widgets/back_scope.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('onboarding: back goes one screen, then asks, then exits', (
    t,
  ) async {
    var exits = 0;
    BackScope.exit = () => exits++;
    SharedPreferences.setMockInitialValues({'langCode': 'en'});
    final prefs = await SharedPreferences.getInstance();
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [prefsProvider.overrideWithValue(prefs)],
        child: const MaterialApp(locale: Locale('en'), home: OnboardingPage()),
      ),
    );
    await t.pumpAndSettle();
    final pageView = find.byType(PageView);
    int page() => t.widget<PageView>(pageView).controller!.page!.round();

    Future<void> back() async {
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
    }

    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    expect(page(), 2);
    await back();
    expect(page(), 1);
    await back();
    expect(page(), 0);
    expect(find.byType(SnackBar), findsNothing);
    expect(exits, 0);
    await back();
    expect(find.byType(SnackBar), findsOneWidget);
    expect(exits, 0);
    await back();
    expect(exits, 1);
    await t.pump(const Duration(seconds: 3));
  });
}
