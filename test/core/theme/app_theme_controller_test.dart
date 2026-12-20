import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/theme/app_theme_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('defaults to dark mode and persists the selected appearance', () async {
    final preferences = await PreferencesManager.create();
    final controller = AppThemeController(preferences: preferences);
    addTearDown(controller.dispose);

    expect(controller.isDarkMode, isTrue);

    await controller.setDarkMode(false);

    expect(controller.isDarkMode, isFalse);
    expect(preferences.isDarkMode, isFalse);
  });

  test('serializes quick consecutive appearance changes', () async {
    final preferences = await PreferencesManager.create();
    final controller = AppThemeController(preferences: preferences);
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);

    await Future.wait([
      controller.setDarkMode(false),
      controller.setDarkMode(true),
    ]);

    expect(controller.isDarkMode, isTrue);
    expect(preferences.isDarkMode, isTrue);
    expect(notifications, 2);
  });
}
