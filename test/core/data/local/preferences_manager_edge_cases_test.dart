import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'appearance and onboarding preferences have safe defaults and persist',
    () async {
      final preferences = await PreferencesManager.create();

      expect(preferences.isDarkMode, isTrue);
      expect(preferences.onboardingComplete, isFalse);

      await preferences.setDarkMode(false);
      await preferences.setOnboardingComplete(true);

      expect(preferences.isDarkMode, isFalse);
      expect(preferences.onboardingComplete, isTrue);
    },
  );

  test('report and decay day keys reject invalid writes and ignore invalid legacy values', () async {
    final preferences = await PreferencesManager.create();

    await expectLater(
      preferences.setLastReportDay('2026-02-30'),
      throwsFormatException,
    );
    await expectLater(
      preferences.setLastDailyDecayDay('2026-2-03'),
      throwsFormatException,
    );
    expect(preferences.lastReportDay, isNull);
    expect(preferences.lastDailyDecayDay, isNull);

    await preferences.setLastReportDay('2026-12-23');
    await preferences.setLastDailyDecayDay('2026-12-22');
    expect(preferences.lastReportDay, '2026-12-23');
    expect(preferences.lastDailyDecayDay, '2026-12-22');
  });

  test(
    'active session storage accepts JSON objects only and clears safely',
    () async {
      final preferences = await PreferencesManager.create();

      for (final invalid in ['not-json', 'null', '[]', '"session"', '12']) {
        await expectLater(
          () => preferences.setActiveSession(invalid),
          throwsFormatException,
          reason: 'Expected $invalid to be rejected',
        );
      }

      await preferences.setActiveSession('{"id":"session-1"}');
      expect(preferences.activeSession, '{"id":"session-1"}');
      await preferences.clearActiveSession();
      expect(preferences.activeSession, isNull);
    },
  );

  test('spend and chess active sessions are stored independently', () async {
    final preferences = await PreferencesManager.create();

    await preferences.setActiveSpendSession('{"id":"spend-1"}');
    await preferences.setActiveChessSession('{"id":"chess-1"}');

    expect(preferences.activeSpendSession, '{"id":"spend-1"}');
    expect(preferences.activeChessSession, '{"id":"chess-1"}');

    await preferences.clearActiveSpendSession();
    expect(preferences.activeSpendSession, isNull);
    expect(preferences.activeChessSession, '{"id":"chess-1"}');

    await preferences.clearActiveChessSession();
    expect(preferences.activeChessSession, isNull);
  });

  test('wrongly typed legacy preferences fall back to safe defaults', () async {
    SharedPreferences.setMockInitialValues({
      PrefKeys.isDarkMode: 'dark',
      PrefKeys.onboardingComplete: 'yes',
      PrefKeys.lastReportDay: 20261223,
      PrefKeys.brainGameAccumulatedSeconds: '120',
    });
    final preferences = await PreferencesManager.create();

    expect(preferences.isDarkMode, isTrue);
    expect(preferences.onboardingComplete, isFalse);
    expect(preferences.lastReportDay, isNull);
    expect(preferences.brainGameAccumulatedSeconds, 0);
  });
}
