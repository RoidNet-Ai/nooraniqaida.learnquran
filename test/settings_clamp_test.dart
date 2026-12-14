import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noorani_qaida/core/store/app_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppState> load(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [prefsProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    return container.read(appProvider);
  }

  test(
    'a stored setting outside the control list is replaced by the default',
    () async {
      final state = await load({
        'langCode': 'xx',
        'themeCode': 'neon',
        'textScale': 3.0,
        'arabicScale': 0.1,
      });
      expect(state.langCode, 'system');
      expect(state.themeCode, 'system');
      expect(state.textScale, AppStore.textScaleMax);
      expect(state.arabicScale, AppStore.arabicScaleMin);
    },
  );

  test('a stored setting the controls offer is kept as it is', () async {
    final state = await load({
      'langCode': 'ar',
      'themeCode': 'dark',
      'textScale': 1.1,
      'arabicScale': 1.2,
    });
    expect(state.langCode, 'ar');
    expect(state.themeCode, 'dark');
    expect(state.textScale, 1.1);
    expect(state.arabicScale, 1.2);
  });

  test(
    'a stored speed or repeat count outside the controls is reset',
    () async {
      final state = await load({'playbackSpeed': 3.0, 'repeatAyah': 7});
      expect(state.playbackSpeed, 1.0);
      expect(state.repeatAyah, 1);
    },
  );

  test('a stored speed and repeat count the controls offer are kept', () async {
    final state = await load({'playbackSpeed': 1.25, 'repeatAyah': 3});
    expect(state.playbackSpeed, 1.25);
    expect(state.repeatAyah, 3);
  });
}
