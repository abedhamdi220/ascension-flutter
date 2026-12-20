import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/theme/app_theme_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('does not start a queued preference write after disposal', () async {
    final preferences = await PreferencesManager.create();
    final controller = AppThemeController(preferences: preferences);

    final pendingWrite = controller.setDarkMode(false);
    controller.dispose();

    await expectLater(pendingWrite, throwsStateError);
    expect(preferences.isDarkMode, isTrue);
  });

  test('rejects appearance changes requested after disposal', () async {
    final preferences = await PreferencesManager.create();
    final controller = AppThemeController(preferences: preferences);
    controller.dispose();

    await expectLater(controller.setDarkMode(false), throwsStateError);
    expect(preferences.isDarkMode, isTrue);
  });
}
