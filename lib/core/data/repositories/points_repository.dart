import 'package:hive_ce/hive.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/models/points_entry_model.dart';

class PointsRepository {
  PointsRepository(this._box);

  final Box<PointsEntryModel> _box;

  bool _indexDirty = true;
  int _indexedLength = -1;
  List<PointsEntryModel> _entriesCache = const [];
  Map<String, int> _skillXpById = const {};
  Map<String, int> _characterXpByDay = const {};
  Set<String> _activeDayKeys = const {};
  int _totalCharacterXp = 0;
  int? _latestAt;
  int _quarantinedEntryCount = 0;

  PointsEntryModel? getByIdempotencyKey(String key) {
    final entry = _box.get(key);
    return entry != null && _isValidEntry(entry) ? entry : null;
  }

  Future<void> save(String idempotencyKey, PointsEntryModel entry) async {
    if (idempotencyKey.trim().isEmpty || !_isValidEntry(entry)) {
      throw const FormatException(
        'Cannot persist an invalid points ledger entry.',
      );
    }
    await _box.put(idempotencyKey, entry);
    _invalidateIndex();
  }

  Future<void> saveAll(Map<String, PointsEntryModel> entries) async {
    if (entries.isEmpty) return;
    for (final entry in entries.entries) {
      if (entry.key.trim().isEmpty || !_isValidEntry(entry.value)) {
        throw const FormatException(
          'Cannot persist an invalid points ledger batch.',
        );
      }
    }
    await _box.putAll(entries);
    _invalidateIndex();
  }

  bool _isValidEntry(PointsEntryModel entry) {
    if (entry.at <= 0 ||
        entry.skillXp < 0 ||
        entry.characterXp < 0 ||
        (entry.skillXp == 0 && entry.characterXp == 0) ||
        ![1, 2, 3].contains(entry.weight) ||
        entry.sourceOrNull == null ||
        (entry.skillXp > 0 &&
            (entry.skillId == null || entry.skillId!.trim().isEmpty))) {
      return false;
    }
    try {
      DayKey.parse(entry.dayKey);
    } on FormatException {
      return false;
    }
    return true;
  }

  List<PointsEntryModel> get entries {
    _ensureIndex();
    return _entriesCache;
  }

  int get totalCharacterXp {
    _ensureIndex();
    return _totalCharacterXp;
  }

  int? get latestAt {
    _ensureIndex();
    return _latestAt;
  }

  int get quarantinedEntryCount {
    _ensureIndex();
    return _quarantinedEntryCount;
  }

  Set<String> get activeDayKeys {
    _ensureIndex();
    return _activeDayKeys;
  }

  int sumCharacterXpForDay(String dayKey) {
    _ensureIndex();
    return _characterXpByDay[dayKey] ?? 0;
  }

  int sumSkillXpForSkill(String skillId) {
    _ensureIndex();
    return _skillXpById[skillId] ?? 0;
  }

  Stream<void> watchChanges() => _box.watch().map<void>((_) {
    _invalidateIndex();
  });

  void _invalidateIndex() {
    _indexDirty = true;
  }

  void _ensureIndex() {
    // Runtime writes must go through this repository so invalidation is
    // synchronous. Direct Box writes are reserved for bootstrap/migrations;
    // their Box.watch event invalidates this cache asynchronously, so code
    // performing such a write must await that event before reading aggregates.
    final currentLength = _box.length;
    if (!_indexDirty && _indexedLength == currentLength) return;
    final rawEntries = _box.values.toList(growable: false);
    final entries = rawEntries.where(_isValidEntry).toList(growable: false);
    _quarantinedEntryCount = rawEntries.length - entries.length;
    final skillXpById = <String, int>{};
    final characterXpByDay = <String, int>{};
    final activeDayKeys = <String>{};
    var totalCharacterXp = 0;
    int? latestAt;

    for (final entry in entries) {
      totalCharacterXp += entry.characterXp;
      final skillId = entry.skillId;
      if (skillId != null) {
        skillXpById.update(
          skillId,
          (total) => total + entry.skillXp,
          ifAbsent: () => entry.skillXp,
        );
      }
      characterXpByDay.update(
        entry.dayKey,
        (total) => total + entry.characterXp,
        ifAbsent: () => entry.characterXp,
      );
      if (entry.characterXp >= 1) activeDayKeys.add(entry.dayKey);
      if (latestAt == null || entry.at > latestAt) latestAt = entry.at;
    }

    _entriesCache = List.unmodifiable(entries);
    _skillXpById = Map.unmodifiable(skillXpById);
    _characterXpByDay = Map.unmodifiable(characterXpByDay);
    _activeDayKeys = Set.unmodifiable(activeDayKeys);
    _totalCharacterXp = totalCharacterXp;
    _latestAt = latestAt;
    _indexedLength = currentLength;
    _indexDirty = false;
  }
}
