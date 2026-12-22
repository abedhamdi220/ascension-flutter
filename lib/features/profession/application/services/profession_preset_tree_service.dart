import 'package:life_game/core/clock.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/characteristic_model.dart';
import 'package:life_game/core/models/profession_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/data/repositories/characteristic_repository.dart';
import 'package:life_game/core/data/repositories/profession_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/features/profession/domain/profession_presets.dart';

/// Creates or repairs a preset Profession tree without rebuilding completed trees.
/// The caller serializes mutations so this operation cannot race with user edits.
class ProfessionPresetTreeService {
  ProfessionPresetTreeService({
    required this._professionRepository,
    required this._characteristicRepository,
    required this._skillRepository,
    required this._idGenerator,
    required this._clock,
  });

  final ProfessionRepository _professionRepository;
  final CharacteristicRepository _characteristicRepository;
  final SkillRepository _skillRepository;
  final IdGenerator _idGenerator;
  final GuardedClock _clock;

  Future<ProfessionModel> ensureTree(String presetKey) async {
    final preset = ProfessionPresets.all.firstWhere(
      (item) => item.presetKey == presetKey,
      orElse: () => throw ArgumentError.value(presetKey, 'presetKey'),
    );
    final existing = _professionRepository.getCurrent();
    if (existing != null && existing.presetKey != presetKey) {
      throw StateError('A different profession is already selected.');
    }
    if (existing != null && existing.presetTreeInitialized) {
      return existing;
    }

    final now = _clock.stamp().toUtc().millisecondsSinceEpoch;
    final currentProfession =
        existing ??
        ProfessionModel(
          id: _idGenerator.next(),
          presetKey: preset.presetKey,
          name: preset.name,
          createdAt: now,
          presetTreeInitialized: false,
        );
    if (existing == null) {
      await _professionRepository.save(currentProfession);
    }

    // Reuse stable preset keys first, then recover renamed legacy records by
    // their structural slot. Create only genuinely missing nodes.
    for (
      var characteristicIndex = 0;
      characteristicIndex < preset.characteristics.length;
      characteristicIndex++
    ) {
      final characteristicPreset = preset.characteristics[characteristicIndex];
      final savedCharacteristics = _characteristicRepository.getByProfession(
        currentProfession.id,
      );
      final characteristicMatches = savedCharacteristics
          .where((item) => item.presetKey == characteristicPreset.presetKey)
          .toList(growable: false);
      if (characteristicMatches.length > 1) {
        throw StateError(
          'Duplicate preset characteristic: ${characteristicPreset.presetKey}',
        );
      }

      // A user rename intentionally clears presetKey. During recovery of a
      // legacy/incomplete setup, reuse the same structural slot instead of
      // inserting a duplicate renamed characteristic.
      final renamedSlotMatches = characteristicMatches.isEmpty
          ? savedCharacteristics
                .where(
                  (item) =>
                      item.presetKey == null &&
                      item.order == characteristicIndex,
                )
                .toList(growable: false)
          : const <CharacteristicModel>[];
      if (renamedSlotMatches.length > 1) {
        throw StateError(
          'Ambiguous preset characteristic slot: ${characteristicPreset.presetKey}',
        );
      }
      final existingCharacteristic = characteristicMatches.isNotEmpty
          ? characteristicMatches.single
          : renamedSlotMatches.isNotEmpty
          ? renamedSlotMatches.single
          : null;
      final characteristic =
          existingCharacteristic ??
          CharacteristicModel(
            id: _idGenerator.next(),
            professionId: currentProfession.id,
            presetKey: characteristicPreset.presetKey,
            name: characteristicPreset.name,
            order: characteristicIndex,
          );
      if (existingCharacteristic == null) {
        await _characteristicRepository.save(characteristic);
      }

      for (
        var skillIndex = 0;
        skillIndex < characteristicPreset.skills.length;
        skillIndex++
      ) {
        final skillPreset = characteristicPreset.skills[skillIndex];
        var parentId = await _ensurePresetSkill(
          presetKey: skillPreset.presetKey,
          name: skillPreset.name,
          characteristicId: characteristic.id,
          parentSkillId: null,
          order: skillIndex,
          createdAt: now,
        );
        for (
          var treeIndex = 0;
          treeIndex < skillPreset.tree.length;
          treeIndex++
        ) {
          final nodePreset = skillPreset.tree[treeIndex];
          parentId = await _ensurePresetSkill(
            presetKey: nodePreset.presetKey,
            name: nodePreset.name,
            characteristicId: characteristic.id,
            parentSkillId: parentId,
            order: treeIndex,
            createdAt: now,
          );
        }
      }
    }

    // Persist completion only after all characteristics and skill nodes were
    // successfully written. A crash before this point safely retries on next
    // entry; completed/user-customized trees are left untouched afterwards.
    final completedProfession = currentProfession.copyWith(
      presetTreeInitialized: true,
    );
    await _professionRepository.save(completedProfession);
    return completedProfession;
  }

  Future<String> _ensurePresetSkill({
    required String presetKey,
    required String name,
    required String characteristicId,
    required String? parentSkillId,
    required int order,
    required int createdAt,
  }) async {
    final savedSkills = _skillRepository
        .getByCharacteristic(characteristicId)
        .where((skill) => skill.kind == SkillKindEnum.profession)
        .toList(growable: false);
    final matches = savedSkills
        .where(
          (skill) =>
              skill.presetKey == presetKey &&
              skill.parentSkillId == parentSkillId,
        )
        .toList(growable: false);
    if (matches.length > 1) {
      throw StateError('Duplicate preset skill: $presetKey');
    }
    if (matches.isNotEmpty) return matches.single.id;

    // Renaming a preset skill clears its presetKey. Reuse an unkeyed skill in
    // the same parent/order slot so a recovery does not duplicate that skill.
    final renamedSlotMatches = savedSkills
        .where(
          (skill) =>
              skill.presetKey == null &&
              skill.parentSkillId == parentSkillId &&
              skill.order == order,
        )
        .toList(growable: false);
    if (renamedSlotMatches.length > 1) {
      throw StateError('Ambiguous preset skill slot: $presetKey');
    }
    if (renamedSlotMatches.isNotEmpty) return renamedSlotMatches.single.id;

    final skill = SkillModel.fromKind(
      id: _idGenerator.next(),
      kind: SkillKindEnum.profession,
      name: name,
      presetKey: presetKey,
      characteristicId: characteristicId,
      parentSkillId: parentSkillId,
      order: order,
      remainderSeconds: 0,
      customActivities: const [],
      createdAt: createdAt,
    );
    await _skillRepository.save(skill);
    return skill.id;
  }
}
