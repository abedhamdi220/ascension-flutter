import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/domain/characteristic_rules.dart';
import 'package:life_game/core/domain/skill_curve.dart';
import 'package:life_game/core/domain/skill_tree_rules.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/mixins/safe_notify_mixin.dart';
import 'package:life_game/core/models/characteristic_model.dart';
import 'package:life_game/core/models/profession_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/data/repositories/characteristic_repository.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/data/repositories/profession_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/services/skill_session_deletion_guard.dart';
import 'package:life_game/features/profession/application/services/profession_preset_tree_service.dart';

class ProfessionController extends ChangeNotifier with SafeNotifyMixin {
  late final ProfessionPresetTreeService _presetTreeService =
      ProfessionPresetTreeService(
        professionRepository: _professionRepository,
        characteristicRepository: _characteristicRepository,
        skillRepository: _skillRepository,
        idGenerator: _idGenerator,
        clock: _clock,
      );
  ProfessionController({
    required this._professionRepository,
    required this._characteristicRepository,
    required this._skillRepository,
    required this._pointsRepository,
    required this._sessionGuard,
    required this._idGenerator,
    required this._clock,
  }) {
    _professionSubscription = _professionRepository.watchChanges().listen(
      (_) => notifyListeners(),
    );
    _characteristicSubscription = _characteristicRepository
        .watchChanges()
        .listen((_) => notifyListeners());
    _skillSubscription = _skillRepository.watchChanges().listen(
      (_) => notifyListeners(),
    );
    _pointsSubscription = _pointsRepository.watchChanges().listen(
      (_) => notifyListeners(),
    );
  }

  final ProfessionRepository _professionRepository;
  final CharacteristicRepository _characteristicRepository;
  final SkillRepository _skillRepository;
  final PointsRepository _pointsRepository;
  final SkillSessionDeletionGuard _sessionGuard;
  final IdGenerator _idGenerator;
  final GuardedClock _clock;
  late final StreamSubscription<void> _professionSubscription;
  late final StreamSubscription<void> _characteristicSubscription;
  late final StreamSubscription<void> _skillSubscription;
  late final StreamSubscription<void> _pointsSubscription;
  Future<void> _mutationTail = Future<void>.value();

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final completer = Completer<T>();
    _mutationTail = _mutationTail.then((_) async {
      try {
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  ProfessionModel? get profession => _professionRepository.getCurrent();

  List<CharacteristicModel> get characteristics {
    final current = profession;
    return current == null
        ? const []
        : _characteristicRepository.getByProfession(current.id);
  }

  /// Only level-one skills are included; tree nodes are excluded from the characteristic average.
  /// This also prevents an old Foundation record from leaking into Profession calculations.
  List<SkillModel> skillsFor(String characteristicId) => _skillRepository
      .getByCharacteristic(characteristicId)
      .where(
        (skill) =>
            skill.kind == SkillKindEnum.profession &&
            skill.parentSkillId == null,
      )
      .toList(growable: false);

  bool _ownsCharacteristic(String characteristicId) {
    final current = profession;
    final characteristic = _characteristicRepository.getById(characteristicId);
    return current != null && characteristic?.professionId == current.id;
  }

  bool _belongsToCurrentProfession(SkillModel skill) {
    final characteristicId = skill.characteristicId;
    return skill.kind == SkillKindEnum.profession &&
        characteristicId != null &&
        _ownsCharacteristic(characteristicId);
  }

  List<SkillModel> childrenOf(String skillId) {
    final parent = _skillRepository.getById(skillId);
    if (parent == null || !_belongsToCurrentProfession(parent)) {
      return const [];
    }
    return _skillRepository
        .getChildren(skillId)
        .where(
          (child) =>
              child.kind == SkillKindEnum.profession &&
              child.characteristicId == parent.characteristicId,
        )
        .toList(growable: false);
  }

  SkillModel? skillById(String id) => _skillRepository.getById(id);

  int skillXp(String skillId) => _pointsRepository.sumSkillXpForSkill(skillId);

  int characteristicLevel(String characteristicId) =>
      CharacteristicRules.levelFor(
        skillsFor(characteristicId),
        _pointsRepository.sumSkillXpForSkill,
      );

  double characteristicProgress(String characteristicId) =>
      CharacteristicRules.progressFor(
        skillsFor(characteristicId),
        _pointsRepository.sumSkillXpForSkill,
      );

  int get overallLevel => CharacteristicRules.levelForGroups(
    characteristics.map((item) => skillsFor(item.id)),
    _pointsRepository.sumSkillXpForSkill,
  );

  double get overallProgress => CharacteristicRules.progressForGroups(
    characteristics.map((item) => skillsFor(item.id)),
    _pointsRepository.sumSkillXpForSkill,
  );

  Future<ProfessionModel> createFromPreset(String presetKey) =>
      _serialize(() => _presetTreeService.ensureTree(presetKey));

  /// Completes a preset tree left partially written by an interrupted setup.
  /// A completed preset is not rebuilt, so user deletions remain intentional.
  Future<void> ensureCurrentPresetTree() => _serialize(() async {
    final current = profession;
    final presetKey = current?.presetKey;
    if (current == null || presetKey == null || current.presetTreeInitialized) {
      return;
    }
    await _presetTreeService.ensureTree(presetKey);
  });

  Future<ProfessionModel> createCustomProfession(String name) =>
      _serialize(() async {
        if (profession != null) {
          throw StateError('Profession can only be selected once.');
        }
        final cleanName = name.trim();
        if (cleanName.isEmpty) throw ArgumentError.value(name, 'name');
        final model = ProfessionModel(
          id: _idGenerator.next(),
          name: cleanName,
          createdAt: _clock.stamp().toUtc().millisecondsSinceEpoch,
        );
        await _professionRepository.save(model);
        return model;
      });

  Future<void> renameProfession(String name) => _serialize(() async {
    var current = profession;
    final clean = name.trim();
    if (current == null || clean.isEmpty) {
      throw ArgumentError.value(name, 'name');
    }
    // Never clear the preset key while its initial tree is only partially
    // persisted; doing so would make startup recovery unable to resume it.
    final pendingPresetKey = current.presetKey;
    if (pendingPresetKey != null && !current.presetTreeInitialized) {
      current = await _presetTreeService.ensureTree(pendingPresetKey);
    }
    await _professionRepository.save(
      current.copyWith(name: clean, clearPresetKey: true),
    );
  });

  Future<CharacteristicModel> addCharacteristic(String name) =>
      _serialize(() async {
        final current = profession;
        final clean = name.trim();
        if (current == null) throw StateError('Choose a profession first.');
        if (clean.isEmpty) throw ArgumentError.value(name, 'name');
        final model = CharacteristicModel(
          id: _idGenerator.next(),
          professionId: current.id,
          name: clean,
          order: characteristics.length,
        );
        await _characteristicRepository.save(model);
        return model;
      });

  Future<void> renameCharacteristic(String id, String name) =>
      _serialize(() async {
        final current = _characteristicRepository.getById(id);
        final clean = name.trim();
        if (current == null || !_ownsCharacteristic(id) || clean.isEmpty) {
          throw ArgumentError.value(name, 'name');
        }
        await _characteristicRepository.save(
          current.copyWith(name: clean, clearPresetKey: true),
        );
      });

  Future<void> deleteCharacteristic(String id) => _serialize(() async {
    final current = _characteristicRepository.getById(id);
    if (current == null) return;
    if (!_ownsCharacteristic(id)) {
      throw StateError(
        'Characteristic does not belong to the selected profession.',
      );
    }
    // Include every skill row owned by this characteristic, not only nodes
    // reachable from a healthy root; this also removes orphaned legacy rows.
    final skills = _skillRepository
        .getByCharacteristic(id)
        .where((skill) => skill.kind == SkillKindEnum.profession)
        .toList(growable: false);
    final ids = skills.map((skill) => skill.id).toSet();

    await _sessionGuard.runWithNoActiveSessionFor(ids, () async {
      try {
        await _skillRepository.deleteMany(ids);
        await _characteristicRepository.delete(id);
      } catch (error, stackTrace) {
        await _restoreCharacteristicDeletion(
          characteristic: current,
          skills: skills,
          originalError: error,
          originalStack: stackTrace,
        );
      }
    });
  });

  Future<SkillModel> addSkill({
    required String characteristicId,
    required String name,
  }) => _serialize(() async {
    if (!_ownsCharacteristic(characteristicId)) {
      throw StateError(
        'Characteristic does not belong to the selected profession.',
      );
    }
    final clean = name.trim();
    if (clean.isEmpty) throw ArgumentError.value(name, 'name');
    final model = SkillModel.fromKind(
      id: _idGenerator.next(),
      kind: SkillKindEnum.profession,
      name: clean,
      characteristicId: characteristicId,
      order: skillsFor(characteristicId).length,
      remainderSeconds: 0,
      customActivities: const [],
      createdAt: _clock.stamp().toUtc().millisecondsSinceEpoch,
    );
    await _skillRepository.save(model);
    return model;
  });

  Future<SkillModel> addTreeNode({
    required String parentSkillId,
    required String name,
  }) => _serialize(() async {
    final parent = _skillRepository.getById(parentSkillId);
    if (parent == null || parent.kind != SkillKindEnum.profession) {
      throw StateError('Parent profession skill not found.');
    }
    final characteristicId = parent.characteristicId;
    if (characteristicId == null || !_ownsCharacteristic(characteristicId)) {
      throw StateError(
        'The parent skill is not linked to a valid characteristic.',
      );
    }
    final currentDepth = _depthOf(parent);
    if (currentDepth >= 3) {
      throw StateError('Skill trees support depth 3 only.');
    }
    final root = _rootOf(parent);
    if (root.characteristicId != characteristicId ||
        root.kind != SkillKindEnum.profession) {
      throw StateError('Skill tree contains an invalid parent relationship.');
    }
    final rootLevel = SkillCurve.levelFor(
      _pointsRepository.sumSkillXpForSkill(root.id),
    );
    if (!SkillTreeRules.canOpenDepth(rootLevel, currentDepth + 1)) {
      throw StateError('This skill-tree depth is still locked.');
    }
    final clean = name.trim();
    if (clean.isEmpty) throw ArgumentError.value(name, 'name');
    final model = SkillModel.fromKind(
      id: _idGenerator.next(),
      kind: SkillKindEnum.profession,
      name: clean,
      characteristicId: parent.characteristicId,
      parentSkillId: parent.id,
      order: childrenOf(parent.id).length,
      remainderSeconds: 0,
      customActivities: const [],
      createdAt: _clock.stamp().toUtc().millisecondsSinceEpoch,
    );
    await _skillRepository.save(model);
    return model;
  });

  SkillModel _rootOf(SkillModel skill) =>
      SkillTreeRules.rootOf(skill, _skillRepository.getById);

  int _depthOf(SkillModel skill) {
    var depth = 0;
    var current = skill;
    final visited = <String>{skill.id};
    while (current.parentSkillId != null) {
      final parent = _skillRepository.getById(current.parentSkillId!);
      if (parent == null ||
          !visited.add(parent.id) ||
          parent.kind != SkillKindEnum.profession ||
          parent.characteristicId != skill.characteristicId) {
        return 4;
      }
      depth++;
      current = parent;
    }
    return depth;
  }

  Future<void> addActivity({
    required String skillId,
    required String activity,
  }) => _serialize(() async {
    final skill = _skillRepository.getById(skillId);
    final clean = activity.trim();
    if (skill == null || !_belongsToCurrentProfession(skill) || clean.isEmpty) {
      throw ArgumentError.value(activity, 'activity');
    }
    if (skill.customActivities.any(
      (item) => item.toLowerCase() == clean.toLowerCase(),
    )) {
      return;
    }
    await _skillRepository.save(
      skill.copyWith(customActivities: [...skill.customActivities, clean]),
    );
  });

  Future<void> renameSkill(String id, String name) => _serialize(() async {
    final current = _skillRepository.getById(id);
    final clean = name.trim();
    if (current == null ||
        !_belongsToCurrentProfession(current) ||
        clean.isEmpty) {
      throw ArgumentError.value(name, 'name');
    }
    await _skillRepository.save(
      current.copyWith(name: clean, clearPresetKey: true),
    );
  });

  Future<void> deleteSkill(String id) => _serialize(() async {
    final skill = _skillRepository.getById(id);
    if (skill == null) return;
    if (!_belongsToCurrentProfession(skill)) {
      throw StateError('Skill does not belong to the selected profession.');
    }
    final branch = _collectSkillBranch(id);
    final ids = branch.map((item) => item.id).toSet();
    await _sessionGuard.runWithNoActiveSessionFor(ids, () async {
      try {
        await _skillRepository.deleteMany(ids);
      } catch (error, stackTrace) {
        await _restoreDeletedSkills(branch, error, stackTrace);
      }
    });
  });

  List<SkillModel> _collectSkillBranch(String rootId) {
    final result = <SkillModel>[];
    final visited = <String>{};

    void visit(String id) {
      if (!visited.add(id)) return;
      final skill = _skillRepository.getById(id);
      if (skill == null || !_belongsToCurrentProfession(skill)) return;
      for (final child in _skillRepository.getChildren(id)) {
        if (child.kind == SkillKindEnum.profession &&
            child.characteristicId == skill.characteristicId) {
          visit(child.id);
        }
      }
      result.add(skill);
    }

    visit(rootId);
    return result;
  }

  Future<void> _restoreDeletedSkills(
    List<SkillModel> snapshot,
    Object originalError,
    StackTrace originalStack,
  ) async {
    try {
      await _skillRepository.saveMany(snapshot);
    } catch (rollbackError, rollbackStack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: rollbackError,
          stack: rollbackStack,
          library: 'life game profession',
          context: ErrorDescription(
            'while restoring a profession skill branch after deletion failed',
          ),
          informationCollector: () => [
            DiagnosticsProperty<Object>(
              'original deletion error',
              originalError,
            ),
          ],
        ),
      );
    }
    Error.throwWithStackTrace(originalError, originalStack);
  }

  Future<void> _restoreCharacteristicDeletion({
    required CharacteristicModel characteristic,
    required List<SkillModel> skills,
    required Object originalError,
    required StackTrace originalStack,
  }) async {
    try {
      await _skillRepository.saveMany(skills);
    } catch (rollbackError, rollbackStack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: rollbackError,
          stack: rollbackStack,
          library: 'life game profession',
          context: ErrorDescription(
            'while restoring skills after characteristic deletion failed',
          ),
        ),
      );
    }
    try {
      await _characteristicRepository.save(characteristic);
    } catch (rollbackError, rollbackStack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: rollbackError,
          stack: rollbackStack,
          library: 'life game profession',
          context: ErrorDescription(
            'while restoring a characteristic after deletion failed',
          ),
        ),
      );
    }
    Error.throwWithStackTrace(originalError, originalStack);
  }

  @override
  void dispose() {
    unawaited(_professionSubscription.cancel());
    unawaited(_characteristicSubscription.cancel());
    unawaited(_skillSubscription.cancel());
    unawaited(_pointsSubscription.cancel());
    super.dispose();
  }
}
