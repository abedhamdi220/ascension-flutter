import 'package:hive_ce/hive.dart';
import 'package:life_game/core/models/session_model.dart';

class SessionRepository {
  SessionRepository(this._box);

  final Box<SessionModel> _box;

  bool _indexDirty = true;
  int _indexedLength = -1;
  List<SessionModel> _allCache = const [];
  Map<String, List<SessionModel>> _bySkill = const {};
  Map<String, int> _weightedCountBySkillDay = const {};

  List<SessionModel> getAll() {
    _ensureIndex();
    return _allCache;
  }

  SessionModel? getById(String id) => _box.get(id);

  List<SessionModel> getForSkill(String skillId) {
    _ensureIndex();
    return _bySkill[skillId] ?? const [];
  }

  int countWeightedSessionsForSkillOnDay(String skillId, String dayKey) {
    _ensureIndex();
    return _weightedCountBySkillDay[_key(skillId, dayKey)] ?? 0;
  }

  Future<void> save(SessionModel session) async {
    await _box.put(session.id, session);
    _invalidateIndex();
  }

  Stream<void> watchChanges() => _box.watch().map<void>((_) {
    _invalidateIndex();
  });

  void _invalidateIndex() => _indexDirty = true;

  String _key(String skillId, String dayKey) => '$skillId\u0000$dayKey';

  void _ensureIndex() {
    final currentLength = _box.length;
    if (!_indexDirty && _indexedLength == currentLength) return;

    final all = _box.values.toList(growable: false);
    final bySkill = <String, List<SessionModel>>{};
    final weightedCounts = <String, int>{};
    for (final session in all) {
      bySkill.putIfAbsent(session.skillId, () => <SessionModel>[]).add(session);

      if (session.skillXp > 0 && session.weight > 1) {
        final key = _key(session.skillId, session.dayKey);
        weightedCounts.update(key, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    for (final sessions in bySkill.values) {
      sessions.sort((a, b) => b.endedAt.compareTo(a.endedAt));
    }

    _allCache = List.unmodifiable(all);
    _bySkill = Map.unmodifiable({
      for (final entry in bySkill.entries)
        entry.key: List<SessionModel>.unmodifiable(entry.value),
    });
    _weightedCountBySkillDay = Map.unmodifiable(weightedCounts);
    _indexedLength = currentLength;
    _indexDirty = false;
  }
}
