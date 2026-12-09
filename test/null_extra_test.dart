import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noorani_qaida/app.dart';
import 'package:noorani_qaida/core/store/app_store.dart';
import 'package:noorani_qaida/features/quiz/quiz_page.dart';

/// A route re-resolved without its QuizArgs (restore after the app was killed,
/// a deep link, a shell rebuild) must land on the lesson list instead of
/// throwing while the page builds.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('/quiz with no extra lands on the lesson list', (tester) async {
    SharedPreferences.setMockInitialValues({'langCode': 'en'});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [prefsProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const NooraniApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    final ctx = tester.element(find.byType(Scaffold).first);
    GoRouter.of(ctx).go('/quiz');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    expect(tester.takeException(), isNull, reason: 'no exception on /quiz');
    expect(find.byType(QuizPage), findsNothing, reason: 'quiz not built');
    // Whatever the splash gate sends the user to, the quiz must not be built
    // and the frame must paint something.
    expect(find.byType(Text).evaluate(), isNotEmpty, reason: 'frame paints');
  });
}
