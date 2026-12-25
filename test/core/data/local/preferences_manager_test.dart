import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'eye-break reminders default to enabled and persist the selected state',
    () async {
      final preferences = await PreferencesManager.create();

      expect(preferences.eyeBreakEnabled, isTrue);

      await preferences.setEyeBreakEnabled(false);
      expect(preferences.eyeBreakEnabled, isFalse);

      await preferences.setEyeBreakEnabled(true);
      expect(preferences.eyeBreakEnabled, isTrue);
    },
  );

  test('session notification preferences default to enabled and persist independently', () async {
    final preferences = await PreferencesManager.create();

    expect(preferences.spendSessionNotificationsEnabled, isTrue);
    expect(preferences.chessSessionNotificationsEnabled, isTrue);
    expect(preferences.skillSessionNotificationsEnabled, isTrue);

    await preferences.setSpendSessionNotificationsEnabled(false);
    await preferences.setSkillSessionNotificationsEnabled(false);

    expect(preferences.spendSessionNotificationsEnabled, isFalse);
    expect(preferences.chessSessionNotificationsEnabled, isTrue);
    expect(preferences.skillSessionNotificationsEnabled, isFalse);

    await preferences.setSpendSessionNotificationsEnabled(true);
    expect(preferences.spendSessionNotificationsEnabled, isTrue);
    expect(preferences.chessSessionNotificationsEnabled, isTrue);
    expect(preferences.skillSessionNotificationsEnabled, isFalse);
  });

  test(
    'persists and reads the Schulte personal best in milliseconds',
    () async {
      final preferences = await PreferencesManager.create();

      await preferences.setSchulteBestMs(28_450);

      expect(preferences.schulteBestMs, 28_450);
    },
  );

  test('rejects a non-positive Schulte personal best', () async {
    final preferences = await PreferencesManager.create();

    await expectLater(preferences.setSchulteBestMs(0), throwsArgumentError);
  });
}
