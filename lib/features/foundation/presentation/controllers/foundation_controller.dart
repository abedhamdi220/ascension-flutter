import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/enums/points_source_enum.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/services/points_service.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/mixins/safe_notify_mixin.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/services/skill_session_deletion_guard.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';

class FoundationController extends ChangeNotifier with SafeNotifyMixin {
  FoundationController({
    required this._skillRepository,
    required this._pointsRepository,
    required this._pointsService,
    required this._sessionGuard,
    required this._idGenerator,
    required this._clock,
  }) {
    _skillsSubscription = _skillRepository.watchChanges().listen(
      (_) => notifyListeners(),
    );
    _pointsSubscription = _pointsRepository.watchChanges().listen(
      (_) => notifyListeners(),
    );
  }

  final SkillRepository _skillRepository;
  final PointsRepository _pointsRepository;
  final PointsService _pointsService;
  final SkillSessionDeletionGuard _sessionGuard;
  final IdGenerator _idGenerator;
  final GuardedClock _clock;
  late final StreamSubscription<void> _skillsSubscription;
  late final StreamSubscription<void> _pointsSubscription;
  Future<void> _mutationTail = Future<void>.value();
  final Map<String, Future<PointsAwardResult>> _pointAwardsInFlight = {};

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

  List<SkillModel> get rootSkills => _skillRepository.getFoundationRoots();
  List<SkillModel> childrenOf(String skillId) {
    final parent = _skillRepository.getById(skillId);
    if (parent == null || parent.kind != SkillKindEnum.foundation) {
      return const [];
    }
    return _skillRepository
        .getChildren(skillId)
        .where(
          (child) =>
              child.kind == SkillKindEnum.foundation &&
              child.characteristicId == parent.characteristicId,
        )
        .toList(growable: false);
  }

  SkillModel? skillById(String id) => _skillRepository.getById(id);
  int skillXp(String skillId) => _pointsRepository.sumSkillXpForSkill(skillId);

  /// Awards +1 skill XP and +1 character XP directly without a session timer.
  /// Concurrent taps for the same skill share the same in-flight operation;
  /// once it completes, a later intentional tap can award another point.
  Future<PointsAwardResult> addSkillPoint(String skillId) {
    final pending = _pointAwardsInFlight[skillId];
    if (pending != null) return pending;

    final operation = _serialize(() async {
      final skill = _skillRepository.getById(skillId);
      if (skill == null || skill.kind != SkillKindEnum.foundation) {
        throw StateError('Foundation skill not found.');
      }
      final result = await _pointsService.award(
        skillXp: 1,
        characterXp: 1,
        source: PointsSourceEnum.skillSession,
        weight: EconomyConfig.weightTimeOnly,
        idempotencyKey: 'foundation_point:${skill.id}:${_idGenerator.next()}',
        skillId: skill.id,
        skillKindKey: skill.kindKey,
      );
      notifyListeners();
      return result;
    });
    late final Future<PointsAwardResult> sharedOperation;
    sharedOperation = operation.whenComplete(() {
      if (identical(_pointAwardsInFlight[skillId], sharedOperation)) {
        _pointAwardsInFlight.remove(skillId);
      }
    });
    _pointAwardsInFlight[skillId] = sharedOperation;
    return sharedOperation;
  }

  Future<SkillModel> addSubskill({
    required String rootSkillId,
    required String name,
  }) => _serialize(() async {
    final root = _skillRepository.getById(rootSkillId);
    if (root == null || !root.isFixedFoundation) {
      throw StateError('A fixed Foundation root is required.');
    }
    final cleanName = name.trim();
    if (cleanName.isEmpty) throw ArgumentError.value(name, 'name');
    final now = _clock.stamp().toUtc().millisecondsSinceEpoch;
    final model = SkillModel.fromKind(
      id: _idGenerator.next(),
      kind: SkillKindEnum.foundation,
      name: cleanName,
      order: childrenOf(rootSkillId).length,
      remainderSeconds: 0,
      customActivities: const [],
      createdAt: now,
      parentSkillId: rootSkillId,
    );
    await _skillRepository.save(model);
    return model;
  });

  Future<void> addActivity({
    required String skillId,
    required String activity,
  }) => _serialize(() async {
    final skill = _skillRepository.getById(skillId);
    if (skill == null || skill.kind != SkillKindEnum.foundation) {
      throw StateError('Foundation skill not found.');
    }
    final value = activity.trim();
    if (value.isEmpty) throw ArgumentError.value(activity, 'activity');
    if (skill.customActivities.any(
      (item) => item.toLowerCase() == value.toLowerCase(),
    )) {
      return;
    }
    await _skillRepository.save(
      skill.copyWith(customActivities: [...skill.customActivities, value]),
    );
  });

  Future<void> renameSkill({required String skillId, required String name}) =>
      _serialize(() async {
        final skill = _skillRepository.getById(skillId);
        if (skill == null || skill.kind != SkillKindEnum.foundation) {
          throw StateError('Foundation skill not found.');
        }
        if (skill.isFixedFoundation) {
          throw StateError('Fixed Foundation skills cannot be renamed.');
        }
        final cleanName = name.trim();
        if (cleanName.isEmpty) throw ArgumentError.value(name, 'name');
        await _skillRepository.save(skill.copyWith(name: cleanName));
      });

  Future<void> deleteSubskill(String skillId) => _serialize(() async {
    final skill = _skillRepository.getById(skillId);
    if (skill == null) return;
    if (skill.kind != SkillKindEnum.foundation) {
      throw StateError('Only Foundation skills can be deleted here.');
    }
    if (skill.isFixedFoundation) {
      throw StateError('Fixed Foundation skills cannot be deleted.');
    }

    final branch = _collectBranch(skillId);
    final ids = branch.map((item) => item.id).toSet();
    await _sessionGuard.runWithNoActiveSessionFor(ids, () async {
      try {
        await _skillRepository.deleteMany(ids);
      } catch (error, stackTrace) {
        await _restoreDeletedSkills(branch, error, stackTrace);
      }
    });
  });

  List<SkillModel> _collectBranch(String rootId) {
    final result = <SkillModel>[];
    final visited = <String>{};

    void visit(String id) {
      if (!visited.add(id)) return;
      final skill = _skillRepository.getById(id);
      if (skill == null || skill.kind != SkillKindEnum.foundation) return;
      for (final child in _skillRepository.getChildren(id)) {
        if (child.kind == SkillKindEnum.foundation &&
            child.characteristicId == skill.characteristicId) {
          visit(child.id);
        }
      }
      // Post-order keeps parent links intact until all descendants are gone.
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
          library: 'life game foundation',
          context: ErrorDescription(
            'while restoring a Foundation skill branch after deletion failed',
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

  @override
  void dispose() {
    unawaited(_skillsSubscription.cancel());
    unawaited(_pointsSubscription.cancel());
    super.dispose();
  }
}
