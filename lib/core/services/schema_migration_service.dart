import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';


class SchemaMigrationService {
  const SchemaMigrationService(this._preferences);

  final PreferencesManager _preferences;

  Future<void> run() async {
    var currentVersion = _preferences.schemaVersion;
    if (currentVersion < 0) {
      throw StateError('Stored schema version cannot be negative.');
    }
    if (currentVersion > Constants.schemaVersion) {
      throw StateError(
        'This app supports data schema ${Constants.schemaVersion}, '
        'but the stored data uses schema $currentVersion. Update the app '
        'instead of opening this data with an older version.',
      );
    }

    while (currentVersion < Constants.schemaVersion) {
      final nextVersion = currentVersion + 1;
      switch (nextVersion) {
        case 1:
          // Version 1 is the first persisted schema in this codebase.
          // Existing records already use its field IDs and stable enum keys.
          break;
        case 2:
          // Focus adds a new attentionLogBox with reserved typeId 7.
          // Existing profile/progress/ledger records are not rewritten.
          break;
        case 3:
          // Plan opens its reserved goal/task/achievement boxes. TaskModel's
          // optional `cancelled` field is appended at field 8; old records
          // default to false in the adapter, so no destructive rewrite is needed.
          break;
        case 4:
          // Inventory opens its reserved selection box (typeId 13). SessionModel
          // appends an optional skillKindKey at field 10; older records read null.
          // No existing record is rewritten and unlocks remain derived.
          break;
        case 5:
          // PointsEntryModel appends optional skillKindKey at field 7 so reports
          // retain historical Foundation/Profession classification after a skill
          // is deleted. Old rows read null and use a safe repository fallback.
          // The append is backward-compatible; no records need rewriting.
          break;
        case 6:
          // Daily rank snapshots open in reserved dailyRankSnapshotBox
          // (typeId 15) to freeze Epic/Legendary requirements per day.
          // No existing records are rewritten.
          break;
        default:
          throw StateError(
            'No migration is registered for schema $nextVersion.',
          );
      }

      // Advance only after the migration step has completed successfully.
      await _preferences.setSchemaVersion(nextVersion);
      currentVersion = nextVersion;
    }
  }
}
