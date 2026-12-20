import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/services/schema_migration_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'fresh installation migrates the persisted schema to the current version',
    () async {
      final preferences = await PreferencesManager.create();

      await SchemaMigrationService(preferences).run();

      expect(preferences.schemaVersion, Constants.schemaVersion);
      expect(Constants.schemaVersion, 6);
    },
  );

  test('existing schema v2 advances through current schema without resetting preferences', () async {
    SharedPreferences.setMockInitialValues({
      PrefKeys.schemaVersion: 2,
      PrefKeys.onboardingComplete: true,
    });
    final preferences = await PreferencesManager.create();

    await SchemaMigrationService(preferences).run();

    expect(preferences.schemaVersion, Constants.schemaVersion);
    expect(preferences.onboardingComplete, isTrue);
  });

  test(
    'schema v4 adds historical skill classification and rank snapshots without rewriting records',
    () async {
      SharedPreferences.setMockInitialValues({
        PrefKeys.schemaVersion: 4,
        PrefKeys.onboardingComplete: true,
      });
      final preferences = await PreferencesManager.create();

      await SchemaMigrationService(preferences).run();

      expect(preferences.schemaVersion, 6);
      expect(preferences.onboardingComplete, isTrue);
    },
  );

  test(
    'future schema is rejected without downgrading the stored version',
    () async {
      SharedPreferences.setMockInitialValues({PrefKeys.schemaVersion: 7});
      final preferences = await PreferencesManager.create();

      await expectLater(
        SchemaMigrationService(preferences).run(),
        throwsA(isA<StateError>()),
      );
      expect(preferences.schemaVersion, 7);
    },
  );
}
