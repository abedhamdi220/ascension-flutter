import 'package:hive_ce/hive.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/models/skill_model.dart';

class SkillRepository {
  SkillRepository(this._box);

  final Box<SkillModel> _box;

  bool _indexDirty = true;
  int _indexedLength = -1;
  List<SkillModel> _allCache = const [];
  Map<String, List<SkillModel>> _childrenByParent = const {};
  Map<String, List<SkillModel>> _skillsByCharacteristic = const {};
  Map<String, SkillModel> _foundationBySystemKey = const {};
  List<SkillModel> _foundationRoots = const [];

  List<SkillModel> getAll() {
    _ensureIndex();
    return _allCache;
  }

  SkillModel? getById(String id) {
    final skill = _box.get(id);
    return skill?.kindOrNull == null ? null : skill;
  }

  List<SkillModel> getFoundationRoots() {
    _ensureIndex();
    return _foundationRoots;
  }

  List<SkillModel> getChildren(String parentId) {
    _ensureIndex();
    return _childrenByParent[parentId] ?? const [];
  }

  List<SkillModel> getByCharacteristic(String characteristicId) {
    _ensureIndex();
    return _skillsByCharacteristic[characteristicId] ?? const [];
  }

  SkillModel? getBySystemKey(String systemKey) {
    _ensureIndex();
    return _foundationBySystemKey[systemKey];
  }

  Future<void> save(SkillModel skill) async {
    if (skill.kindOrNull == null) {
      throw FormatException(
        'Cannot persist unknown skill kind: ${skill.kindKey}',
      );
    }
    await _box.put(skill.id, skill);
    _invalidateIndex();
  }

  Future<void> delete(String id) async {
    await _box.delete(id);
    _invalidateIndex();
  }

  Future<void> deleteMany(Iterable<String> ids) async {
    final keys = ids.where((id) => id.isNotEmpty).toSet();
    if (keys.isEmpty) return;
    try {
      await _box.deleteAll(keys);
    } finally {
      _invalidateIndex();
    }
  }

  Future<void> saveMany(Iterable<SkillModel> skills) async {
    final values = <String, SkillModel>{};
    for (final skill in skills) {
      if (skill.kindOrNull == null) {
        throw FormatException(
          'Cannot restore unknown skill kind: ${skill.kindKey}',
        );
      }
      values[skill.id] = skill;
    }
    if (values.isEmpty) return;
    try {
      await _box.putAll(values);
    } finally {
      _invalidateIndex();
    }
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
    // performing such a write must await that event before reading indexes.
    final currentLength = _box.length;
    if (!_indexDirty && _indexedLength == currentLength) return;

    final all = _box.values.toList(growable: false)
      ..sort((a, b) {
        final order = a.order.compareTo(b.order);
        return order != 0 ? order : a.id.compareTo(b.id);
      });
    final children = <String, List<SkillModel>>{};
    final byCharacteristic = <String, List<SkillModel>>{};
    final foundationBySystemKey = <String, SkillModel>{};
    final foundationRoots = <SkillModel>[];

    final validSkills = <SkillModel>[];
    for (final skill in all) {
      final kind = skill.kindOrNull;
      if (kind == null) continue;
      validSkills.add(skill);
      final parentId = skill.parentSkillId;
      if (parentId != null) {
        children.putIfAbsent(parentId, () => <SkillModel>[]).add(skill);
      }
      final characteristicId = skill.characteristicId;
      if (characteristicId != null) {
        byCharacteristic
            .putIfAbsent(characteristicId, () => <SkillModel>[])
            .add(skill);
      }
      if (kind == SkillKindEnum.foundation && parentId == null) {
        foundationRoots.add(skill);
        final systemKey = skill.systemKey;
        if (systemKey != null) foundationBySystemKey[systemKey] = skill;
      }
    }

    _allCache = List.unmodifiable(validSkills);
    _childrenByParent = Map.unmodifiable({
      for (final entry in children.entries)
        entry.key: List<SkillModel>.unmodifiable(entry.value),
    });
    _skillsByCharacteristic = Map.unmodifiable({
      for (final entry in byCharacteristic.entries)
        entry.key: List<SkillModel>.unmodifiable(entry.value),
    });
    _foundationBySystemKey = Map.unmodifiable(foundationBySystemKey);
    _foundationRoots = List.unmodifiable(foundationRoots);
    _indexedLength = currentLength;
    _indexDirty = false;
  }
}
