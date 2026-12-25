import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/constants/foundation_skills.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/domain/character_curve.dart';
import 'package:life_game/core/domain/character_unlock_catalog.dart';
import 'package:life_game/core/domain/focus_rules.dart';
import 'package:life_game/core/enums/attention_event_enum.dart';
import 'package:life_game/core/enums/points_source_enum.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/mixins/safe_notify_mixin.dart';
import 'package:life_game/core/models/session_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/data/repositories/session_repository.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/services/attention_service.dart';
import 'package:life_game/core/services/points_service.dart';
import 'package:life_game/core/services/skill_session_deletion_guard.dart';

enum SkillSessionPauseReason { manual, eyeBreak, completion, recovery }

class ActiveSkillSession {
  const ActiveSkillSession({
    required this.id,
    required this.skillId,
    required this.startedAt,
    required this.carrySecondsAtStart,
    this.pausedAt,
    this.pausedSeconds = 0,
    this.pauseReason,
    this.completionPlan,
    required this.activity,
    required this.activityKey,
  });

  final String id;
  final String skillId;
  final int startedAt;
  final int carrySecondsAtStart;
  final int? pausedAt;
  final int pausedSeconds;
  final SkillSessionPauseReason? pauseReason;
  final SessionCompletionPlan? completionPlan;
  final String? activity;
  final String? activityKey;

  bool get isPaused => pausedAt != null;

  ActiveSkillSession copyWith({
    int? pausedAt,
    int? pausedSeconds,
    SkillSessionPauseReason? pauseReason,
    SessionCompletionPlan? completionPlan,
    bool clearPausedAt = false,
    bool clearPauseReason = false,
    bool clearCompletionPlan = false,
  }) => ActiveSkillSession(
    id: id,
    skillId: skillId,
    startedAt: startedAt,
    carrySecondsAtStart: carrySecondsAtStart,
    pausedAt: clearPausedAt ? null : pausedAt ?? this.pausedAt,
    pausedSeconds: pausedSeconds ?? this.pausedSeconds,
    pauseReason: (clearPauseReason || clearPausedAt)
        ? null
        : pauseReason ?? this.pauseReason,
    completionPlan: clearCompletionPlan
        ? null
        : completionPlan ?? this.completionPlan,
    activity: activity,
    activityKey: activityKey,
  );

  factory ActiveSkillSession.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final skillId = json['skillId'];
    final startedAt = json['startedAt'];
    final carrySeconds = json['carrySecondsAtStart'] ?? 0;
    final pausedAt = json['pausedAt'];
    final pausedSeconds = json['pausedSeconds'] ?? 0;
    final rawPauseReason = json['pauseReason'];
    final activity = json['activity'];
    final activityKey = json['activityKey'];
    final rawCompletionPlan = json['completionPlan'];

    if (id is! String ||
        id.isEmpty ||
        skillId is! String ||
        skillId.isEmpty ||
        startedAt is! int ||
        startedAt <= 0 ||
        carrySeconds is! int ||
        carrySeconds < 0 ||
        carrySeconds >= EconomyConfig.secondsPerPoint ||
        (pausedAt != null && (pausedAt is! int || pausedAt < startedAt)) ||
        pausedSeconds is! int ||
        pausedSeconds < 0 ||
        (rawPauseReason != null && rawPauseReason is! String) ||
        (activity != null && activity is! String) ||
        (activityKey != null && activityKey is! String) ||
        (rawCompletionPlan != null && rawCompletionPlan is! Map)) {
      throw const FormatException('Invalid active skill session payload.');
    }

    final completionPlan = rawCompletionPlan == null
        ? null
        : SessionCompletionPlan.fromJson(
            Map<String, dynamic>.from(rawCompletionPlan as Map),
          );

    SkillSessionPauseReason? pauseReason;
    if (pausedAt != null) {
      // Legacy paused sessions did not persist their reason. Treat them as
      // recovery-paused so a notification action cannot bypass an outstanding
      // Eye Break or completion/recovery flow. The user can still resume from
      // the owning session screen after the app has reconciled its state.
      final reasonName = rawPauseReason as String?;
      pauseReason = switch (reasonName) {
        null =>
          completionPlan != null
              ? SkillSessionPauseReason.completion
              : SkillSessionPauseReason.recovery,
        'manual' => SkillSessionPauseReason.manual,
        'eyeBreak' => SkillSessionPauseReason.eyeBreak,
        'completion' => SkillSessionPauseReason.completion,
        'recovery' => SkillSessionPauseReason.recovery,
        _ => throw const FormatException(
          'Invalid active skill session pause reason.',
        ),
      };
    } else if (rawPauseReason != null) {
      throw const FormatException(
        'A running skill session cannot have a pause reason.',
      );
    }

    if (pausedAt != null) {
      final wallSeconds = (pausedAt - startedAt) ~/ 1000;
      if (pausedSeconds > wallSeconds) {
        throw const FormatException(
          'Paused duration cannot exceed the saved session duration.',
        );
      }
    }

    if (completionPlan != null) {
      if (pausedAt != completionPlan.endedAt ||
          completionPlan.endedAt < startedAt) {
        throw const FormatException(
          'Completion plan must match the frozen session timestamp.',
        );
      }

      final wallSeconds = (completionPlan.endedAt - startedAt) ~/ 1000;
      final rawActiveSeconds = wallSeconds - pausedSeconds;
      final maximumActiveSeconds =
          EconomyConfig.maxUnfinishedSessionHours * 60 * 60;
      final expectedActiveSeconds = rawActiveSeconds.clamp(
        0,
        maximumActiveSeconds,
      );
      final carriedSeconds = carrySeconds + completionPlan.activeSeconds;
      final expectedBlocks = carriedSeconds ~/ EconomyConfig.secondsPerPoint;
      final expectedRemainder = carriedSeconds % EconomyConfig.secondsPerPoint;

      if (completionPlan.activeSeconds != expectedActiveSeconds ||
          completionPlan.completedBlocks != expectedBlocks ||
          completionPlan.remainderSeconds != expectedRemainder) {
        throw const FormatException(
          'Completion plan does not match the saved session time and carry.',
        );
      }
    }

    return ActiveSkillSession(
      id: id,
      skillId: skillId,
      startedAt: startedAt,
      carrySecondsAtStart: carrySeconds,
      pausedAt: pausedAt as int?,
      pausedSeconds: pausedSeconds,
      pauseReason: pauseReason,
      completionPlan: completionPlan,
      activity: activity as String?,
      activityKey: activityKey as String?,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'skillId': skillId,
    'startedAt': startedAt,
    'carrySecondsAtStart': carrySecondsAtStart,
    'pausedAt': pausedAt,
    'pausedSeconds': pausedSeconds,
    if (pauseReason != null) 'pauseReason': pauseReason!.name,
    'completionPlan': completionPlan?.toJson(),
    'activity': activity,
    'activityKey': activityKey,
  };
}

class SessionCompletionPlan {
  const SessionCompletionPlan({
    required this.requestedWeight,
    required this.appliedWeight,
    required this.completedBlocks,
    required this.remainderSeconds,
    required this.dayKey,
    required this.endedAt,
    required this.activeSeconds,
    required this.skillXp,
    required this.characterXp,
    required this.characterXpPerBlock,
    this.beforeCharacterXp,
  });

  final int requestedWeight;
  final int appliedWeight;
  final int completedBlocks;
  final int remainderSeconds;
  final String dayKey;
  final int endedAt;
  final int activeSeconds;
  final int skillXp;
  final int characterXp;
  final int characterXpPerBlock;

  /// Captured by PointsService inside its serialized ledger mutation, then
  /// persisted before the XP entries are written. Nullable for old saved plans.
  final int? beforeCharacterXp;

  SessionCompletionPlan copyWith({int? beforeCharacterXp}) =>
      SessionCompletionPlan(
        requestedWeight: requestedWeight,
        appliedWeight: appliedWeight,
        completedBlocks: completedBlocks,
        remainderSeconds: remainderSeconds,
        dayKey: dayKey,
        endedAt: endedAt,
        activeSeconds: activeSeconds,
        skillXp: skillXp,
        characterXp: characterXp,
        characterXpPerBlock: characterXpPerBlock,
        beforeCharacterXp: beforeCharacterXp ?? this.beforeCharacterXp,
      );

  factory SessionCompletionPlan.fromJson(Map<String, dynamic> json) {
    final requestedWeight = json['requestedWeight'];
    final appliedWeight = json['appliedWeight'];
    final completedBlocks = json['completedBlocks'];
    final remainderSeconds = json['remainderSeconds'];
    final dayKey = json['dayKey'];
    final endedAt = json['endedAt'];
    final activeSeconds = json['activeSeconds'];
    final skillXp = json['skillXp'];
    final characterXp = json['characterXp'];
    final characterXpPerBlock = json['characterXpPerBlock'];
    final beforeCharacterXp = json['beforeCharacterXp'];

    if (requestedWeight is! int ||
        ![1, 2, 3].contains(requestedWeight) ||
        appliedWeight is! int ||
        ![1, 2, 3].contains(appliedWeight) ||
        appliedWeight > requestedWeight ||
        completedBlocks is! int ||
        completedBlocks < 0 ||
        remainderSeconds is! int ||
        remainderSeconds < 0 ||
        remainderSeconds >= EconomyConfig.secondsPerPoint ||
        dayKey is! String ||
        endedAt is! int ||
        endedAt <= 0 ||
        activeSeconds is! int ||
        activeSeconds < 0 ||
        activeSeconds > EconomyConfig.maxUnfinishedSessionHours * 60 * 60 ||
        skillXp is! int ||
        skillXp < 0 ||
        characterXp is! int ||
        characterXp < 0 ||
        characterXpPerBlock is! int ||
        characterXpPerBlock < 0 ||
        (beforeCharacterXp != null &&
            (beforeCharacterXp is! int || beforeCharacterXp < 0)) ||
        skillXp != completedBlocks * appliedWeight ||
        characterXp != completedBlocks * characterXpPerBlock ||
        (completedBlocks == 0 && characterXpPerBlock != 0) ||
        (completedBlocks > 0 &&
            (characterXpPerBlock <
                    (appliedWeight * EconomyConfig.characterXpFactor).round() ||
                characterXpPerBlock >
                    (appliedWeight * EconomyConfig.characterXpFactor).round() +
                        EconomyConfig.activityBonusMax))) {
      throw const FormatException('Invalid session completion plan payload.');
    }

    try {
      DayKey.parse(dayKey);
    } on FormatException {
      throw const FormatException('Invalid session completion plan day key.');
    }

    return SessionCompletionPlan(
      requestedWeight: requestedWeight,
      appliedWeight: appliedWeight,
      completedBlocks: completedBlocks,
      remainderSeconds: remainderSeconds,
      dayKey: dayKey,
      endedAt: endedAt,
      activeSeconds: activeSeconds,
      skillXp: skillXp,
      characterXp: characterXp,
      characterXpPerBlock: characterXpPerBlock,
      beforeCharacterXp: beforeCharacterXp as int?,
    );
  }

  Map<String, Object?> toJson() => {
    'requestedWeight': requestedWeight,
    'appliedWeight': appliedWeight,
    'completedBlocks': completedBlocks,
    'remainderSeconds': remainderSeconds,
    'dayKey': dayKey,
    'endedAt': endedAt,
    'activeSeconds': activeSeconds,
    'skillXp': skillXp,
    'characterXp': characterXp,
    'characterXpPerBlock': characterXpPerBlock,
    'beforeCharacterXp': beforeCharacterXp,
  };
}

class SessionCompletion {
  const SessionCompletion({
    required this.session,
    required this.requestedWeight,
    required this.appliedWeight,
    required this.completedBlocks,
    required this.remainderSeconds,
    this.levelUpResult,
  });

  final SessionModel session;
  final int requestedWeight;
  final int appliedWeight;
  final int completedBlocks;
  final int remainderSeconds;
  final PointsAwardResult? levelUpResult;
}

/// Read-only projection of the result that would be committed for a session.
/// It is calculated by the same rules used to create the durable completion plan.
class SessionCompletionPreview {
  const SessionCompletionPreview({
    required this.requestedWeight,
    required this.appliedWeight,
    required this.completedBlocks,
    required this.activeSeconds,
    required this.skillXp,
    required this.characterXp,
    required this.remainderSeconds,
  });

  final int requestedWeight;
  final int appliedWeight;
  final int completedBlocks;
  final int activeSeconds;
  final int skillXp;
  final int characterXp;
  final int remainderSeconds;

  bool get weightWasLimited => requestedWeight != appliedWeight;

  factory SessionCompletionPreview.fromPlan(SessionCompletionPlan plan) =>
      SessionCompletionPreview(
        requestedWeight: plan.requestedWeight,
        appliedWeight: plan.appliedWeight,
        completedBlocks: plan.completedBlocks,
        activeSeconds: plan.activeSeconds,
        skillXp: plan.skillXp,
        characterXp: plan.characterXp,
        remainderSeconds: plan.remainderSeconds,
      );
}

class SessionService extends ChangeNotifier
    with SafeNotifyMixin
    implements SkillSessionDeletionGuard {
  SessionService({
    required this._preferences,
    required this._skillRepository,
    required this._sessionRepository,
    required this._pointsRepository,
    required this._pointsService,
    required this._attentionService,
    required this._clock,
    required this._idGenerator,
  }) {
    final active = activeSession;
    if (active != null) {
      final lastKnownMs = active.pausedAt ?? active.startedAt;
      _clock.restore(
        DateTime.fromMillisecondsSinceEpoch(lastKnownMs, isUtc: true),
      );
    }
  }

  final PreferencesManager _preferences;
  final SkillRepository _skillRepository;
  final SessionRepository _sessionRepository;
  final PointsRepository _pointsRepository;
  final PointsService _pointsService;
  final AttentionService _attentionService;
  final GuardedClock _clock;
  final IdGenerator _idGenerator;
  Future<void> _mutationTail = Future<void>.value();
  bool _activeSessionLoaded = false;
  ActiveSkillSession? _activeSessionCache;
  String? _pendingFinishFlowSessionId;
  final Map<String, int> _mountedSkillSessionScreens = <String, int>{};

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

  ActiveSkillSession? get activeSession {
    if (_activeSessionLoaded) return _activeSessionCache;
    _activeSessionLoaded = true;
    final raw = _preferences.activeSession;
    if (raw == null || raw.isEmpty) return null;
    try {
      final value = jsonDecode(raw);
      if (value is! Map<String, dynamic>) {
        _clearInvalidPersistedSession();
        return null;
      }
      return _activeSessionCache = ActiveSkillSession.fromJson(value);
    } on FormatException {
      _clearInvalidPersistedSession();
      return null;
    } on TypeError {
      _clearInvalidPersistedSession();
      return null;
    }
  }

  /// Tracks the screen that owns a session so notification actions can
  /// target it instead of pushing a duplicate route for the same session.
  void registerSessionScreen(String sessionId) {
    if (sessionId.trim().isEmpty) return;
    _mountedSkillSessionScreens.update(
      sessionId,
      (count) => count + 1,
      ifAbsent: () => 1,
    );
  }

  void unregisterSessionScreen(String sessionId) {
    final count = _mountedSkillSessionScreens[sessionId];
    if (count == null) return;
    if (count <= 1) {
      _mountedSkillSessionScreens.remove(sessionId);
    } else {
      _mountedSkillSessionScreens[sessionId] = count - 1;
    }
  }

  bool hasRegisteredSessionScreen(String sessionId) =>
      (_mountedSkillSessionScreens[sessionId] ?? 0) > 0;

  /// Requests that the owning SkillSessionScreen open its existing finish
  /// flow. The request is intentionally in-memory: the native notification tap
  /// queue is durable, and the screen consumes this command only after routing.
  void requestFinishFlow(String sessionId) {
    if (isDisposed || sessionId.trim().isEmpty) return;
    _pendingFinishFlowSessionId = sessionId;
    notifyListeners();
  }

  bool consumeFinishFlowRequest(String sessionId) {
    if (_pendingFinishFlowSessionId != sessionId) return false;
    _pendingFinishFlowSessionId = null;
    return true;
  }

  /// A pending plan means XP may already have been written. It must be
  /// completed with the same immutable decision and must never be discarded.
  bool get hasPendingCompletion => activeSession?.completionPlan != null;

  int? get pendingRequestedWeight =>
      activeSession?.completionPlan?.requestedWeight;

  void _clearInvalidPersistedSession() {
    unawaited(_preferences.clearActiveSession().catchError((Object _) {}));
    _activeSessionCache = null;
    _activeSessionLoaded = true;
  }

  Future<void> _persistActiveSession(ActiveSkillSession session) async {
    await _preferences.setActiveSession(jsonEncode(session.toJson()));
    if (_pendingFinishFlowSessionId != null &&
        _pendingFinishFlowSessionId != session.id) {
      _pendingFinishFlowSessionId = null;
    }
    _activeSessionCache = session;
    _activeSessionLoaded = true;
    notifyListeners();
  }

  Future<void> _clearActiveSession() async {
    await _preferences.clearActiveSession();
    _pendingFinishFlowSessionId = null;
    _activeSessionCache = null;
    _activeSessionLoaded = true;
    notifyListeners();
  }

  @override
  Future<T> runWithNoActiveSessionFor<T>(
    Set<String> skillIds,
    Future<T> Function() operation,
  ) => _serialize(() async {
    if (skillIds.isEmpty) return operation();
    final active = activeSession;
    if (active != null && skillIds.contains(active.skillId)) {
      throw StateError(
        'Finish or discard the active skill session before deleting this skill.',
      );
    }

    return operation();
  });

  int elapsedSeconds(ActiveSkillSession session, {bool capUnfinished = true}) {
    final nowMs =
        session.pausedAt ?? _clock.now().toUtc().millisecondsSinceEpoch;
    final rawSeconds =
        ((nowMs - session.startedAt) ~/ 1000) - session.pausedSeconds;
    final nonNegative = rawSeconds < 0 ? 0 : rawSeconds;
    const maximum = EconomyConfig.maxUnfinishedSessionHours * 60 * 60;
    return capUnfinished && nonNegative > maximum ? maximum : nonNegative;
  }

  Future<ActiveSkillSession> startSession({
    required String skillId,
    String? activity,
    String? activityKey,
  }) => _serialize(
    () => _startSession(
      skillId: skillId,
      activity: activity,
      activityKey: activityKey,
    ),
  );

  Future<ActiveSkillSession> _startSession({
    required String skillId,
    String? activity,
    String? activityKey,
  }) async {
    if (activeSession != null) {
      throw StateError('A skill session is already active.');
    }
    final skill = _skillRepository.getById(skillId);
    if (skill == null) {
      throw StateError('Skill not found: $skillId');
    }
    if (skill.remainderSeconds < 0 ||
        skill.remainderSeconds >= EconomyConfig.secondsPerPoint) {
      throw StateError(
        'Skill progress data is invalid. Repair the saved remainder before starting a session.',
      );
    }
    if (!_isActivitySelectionValid(
      skill: skill,
      activity: activity,
      activityKey: activityKey,
    )) {
      throw StateError(
        'The selected activity is no longer available for this skill.',
      );
    }
    final session = ActiveSkillSession(
      id: _idGenerator.next(),
      skillId: skillId,
      startedAt: _clock.stamp().toUtc().millisecondsSinceEpoch,
      carrySecondsAtStart: skill.remainderSeconds,
      activity: activity,
      activityKey: activityKey,
    );
    await _persistActiveSession(session);
    return session;
  }

  bool _isActivitySelectionValid({
    required SkillModel skill,
    required String? activity,
    required String? activityKey,
  }) {
    if (activity == null && activityKey == null) return true;
    if (activity == null ||
        activityKey == null ||
        activity.trim().isEmpty ||
        activityKey.trim().isEmpty) {
      return false;
    }

    final allowedKeys = <String>{};
    if (skill.kind == SkillKindEnum.foundation && skill.isFixedFoundation) {
      for (final preset in FoundationSkills.all) {
        if (preset.systemKey != skill.systemKey) continue;
        allowedKeys.addAll(
          preset.activities.map(
            (item) =>
                SkillActivityKey.foundation(skill.systemKey!, item.presetKey),
          ),
        );
        break;
      }
    }
    allowedKeys.addAll(
      skill.customActivities.map(
        (name) => SkillActivityKey.custom(skill.id, name),
      ),
    );

    if (!allowedKeys.contains(activityKey)) return false;
    if (activityKey.startsWith('skill:')) {
      return activityKey == SkillActivityKey.custom(skill.id, activity);
    }
    return true;
  }

  Future<void> pauseActiveSession() => _serialize(
    () => _pauseActiveSession(reason: SkillSessionPauseReason.manual),
  );

  Future<bool> pauseActiveSessionIfRunning({
    String? expectedSessionId,
    SkillSessionPauseReason reason = SkillSessionPauseReason.manual,
  }) => _serialize(() async {
    final active = activeSession;
    if (active == null ||
        active.isPaused ||
        (expectedSessionId != null && active.id != expectedSessionId)) {
      return false;
    }
    await _persistActiveSession(
      active.copyWith(
        pausedAt: _clock.stamp().toUtc().millisecondsSinceEpoch,
        pauseReason: reason,
      ),
    );
    return true;
  });

  Future<void> _pauseActiveSession({
    SkillSessionPauseReason reason = SkillSessionPauseReason.manual,
  }) async {
    final active = activeSession;
    if (active == null) throw StateError('There is no active skill session.');
    if (active.isPaused) return;
    final paused = active.copyWith(
      pausedAt: _clock.stamp().toUtc().millisecondsSinceEpoch,
      pauseReason: reason,
    );
    await _persistActiveSession(paused);
  }

  Future<void> resumeActiveSession() => _serialize(_resumeActiveSession);

  /// Resumes only the paused session owned by [expectedSessionId].
  ///
  /// The identity check runs inside the serialized mutation queue, preventing
  /// a stale route from resuming a replacement session after an async gap.
  Future<bool> resumeActiveSessionIfPaused({
    required String expectedSessionId,
  }) => _serialize(() async {
    final active = activeSession;
    if (active == null || active.id != expectedSessionId || !active.isPaused) {
      return false;
    }
    await _resumeActiveSession();
    return true;
  });

  Future<void> _resumeActiveSession() async {
    final active = activeSession;
    if (active == null) throw StateError('There is no active skill session.');
    if (active.completionPlan != null) {
      throw StateError(
        'A session with a pending completion must be finalized before it can resume.',
      );
    }
    final pausedAt = active.pausedAt;
    if (pausedAt == null) return;
    _clock.restore(DateTime.fromMillisecondsSinceEpoch(pausedAt, isUtc: true));
    final resumedAt = _clock.stamp().toUtc().millisecondsSinceEpoch;
    final additionalPause = (resumedAt - pausedAt) ~/ 1000;
    final resumed = active.copyWith(
      pausedSeconds:
          active.pausedSeconds + (additionalPause > 0 ? additionalPause : 0),
      clearPausedAt: true,
      clearPauseReason: true,
    );
    await _persistActiveSession(resumed);
  }

  /// Calculates a non-persistent preview using the exact economy rules that
  /// [finishActiveSession] will use. A persisted completion plan is authoritative
  /// and cannot be previewed with a different weight.
  SessionCompletionPreview previewActiveSession({required int weight}) {
    if (![1, 2, 3].contains(weight)) {
      throw ArgumentError.value(weight, 'weight', 'must be 1, 2 or 3');
    }

    final active = activeSession;
    if (active == null) {
      throw StateError('There is no active skill session.');
    }

    final pendingPlan = active.completionPlan;
    if (pendingPlan != null) {
      return SessionCompletionPreview.fromPlan(pendingPlan);
    }

    final skill = _skillRepository.getById(active.skillId);
    if (skill == null) {
      throw StateError('The skill for this session no longer exists.');
    }

    final endedAt =
        active.pausedAt ?? _clock.stamp().toUtc().millisecondsSinceEpoch;
    return SessionCompletionPreview.fromPlan(
      _buildCompletionPlan(
        active: active,
        skill: skill,
        weight: weight,
        endedAt: endedAt,
      ),
    );
  }

  Future<SessionCompletion> finishActiveSession({required int weight}) =>
      _serialize(() => _finishActiveSession(weight: weight));

  /// A completed session remains persisted until its result UI has finished
  /// presenting any Level Up overlay and the user acknowledges the result.
  /// This lets SessionRecoveryCoordinator replay a pending celebration after
  /// process death instead of silently losing it.
  Future<void> acknowledgeCompletion() => _serialize(() async {
    final active = activeSession;
    if (active == null) return;
    if (active.completionPlan == null ||
        _sessionRepository.getById(active.id) == null) {
      throw StateError(
        'The session cannot be acknowledged before its completion is saved.',
      );
    }
    await _clearActiveSession();
  });

  Future<SessionCompletion> _finishActiveSession({required int weight}) async {
    if (![1, 2, 3].contains(weight)) {
      throw ArgumentError.value(weight, 'weight', 'must be 1, 2 or 3');
    }

    final initialActive = activeSession;
    if (initialActive == null) {
      throw StateError('There is no active skill session.');
    }
    var active = initialActive;

    final alreadySaved = _sessionRepository.getById(active.id);
    if (alreadySaved != null) {
      final skillAttentionGain = FocusRules.skillImprovementAmount(
        alreadySaved.skillXp,
      );
      if (skillAttentionGain > 0) {
        await _attentionService.apply(
          event: AttentionEventEnum.skillProgress,
          delta: skillAttentionGain,
          detail: 'Skill improvement',
          operationKey: 'skill-progress:${active.id}',
          durationSeconds: alreadySaved.activeSeconds,
        );
      }

      final plan = active.completionPlan;
      // A legacy completed session may have been saved without its durable
      // completion plan. It cannot carry a recoverable Level Up snapshot, so
      // clear that orphaned active-session marker rather than blocking the
      // result sheet's acknowledgement action.
      if (plan == null) await _clearActiveSession();
      final remainder =
          _skillRepository.getById(active.skillId)?.remainderSeconds ?? 0;
      return SessionCompletion(
        session: alreadySaved,
        requestedWeight: plan?.requestedWeight ?? alreadySaved.weight,
        appliedWeight: alreadySaved.weight,
        completedBlocks:
            plan?.completedBlocks ??
            (alreadySaved.weight == 0
                ? 0
                : alreadySaved.skillXp ~/ alreadySaved.weight),
        remainderSeconds: plan?.remainderSeconds ?? remainder,
        levelUpResult: plan == null
            ? null
            : _levelUpResultForPlan(active, plan),
      );
    }

    if (!active.isPaused && active.completionPlan == null) {
      await _pauseActiveSession(reason: SkillSessionPauseReason.completion);
      active = activeSession!;
    } else if (active.isPaused &&
        active.completionPlan == null &&
        active.pauseReason != SkillSessionPauseReason.completion) {
      active = active.copyWith(pauseReason: SkillSessionPauseReason.completion);
      await _persistActiveSession(active);
    }

    var plan = active.completionPlan;
    if (plan == null) {
      final skill = _skillRepository.getById(active.skillId);
      if (skill == null) {
        await _clearActiveSession();
        throw StateError('The skill for this session no longer exists.');
      }

      final pausedAt = active.pausedAt;
      if (pausedAt == null) {
        throw StateError(
          'The session must be paused before it can be completed.',
        );
      }
      _clock.restore(
        DateTime.fromMillisecondsSinceEpoch(pausedAt, isUtc: true),
      );
      plan = _buildCompletionPlan(
        active: active,
        skill: skill,
        weight: weight,
        endedAt: pausedAt,
      );

      await _persistActiveSession(active.copyWith(completionPlan: plan));
      active = activeSession!;
    }

    var completionPlan = plan;
    final skill = _skillRepository.getById(active.skillId);
    if (skill == null) {
      throw StateError(
        'The skill for this pending session no longer exists. Restore the skill before retrying completion.',
      );
    }

    final awards = List<PointAwardRequest>.generate(
      completionPlan.completedBlocks,
      (blockIndex) => PointAwardRequest(
        skillXp: completionPlan.appliedWeight,
        characterXp: completionPlan.characterXpPerBlock,
        source: PointsSourceEnum.skillSession,
        weight: completionPlan.appliedWeight,
        idempotencyKey: '${active.id}:$blockIndex',
        skillId: skill.id,
        skillKindKey: skill.kindKey,
        dayKey: completionPlan.dayKey,
        at: completionPlan.endedAt,
      ),
      growable: false,
    );
    await _pointsService.awardMany(
      awards: awards,
      beforeCommit: (beforeCharacterXp) async {
        // Capture the baseline once, before the first batch ledger write.
        // Keep it unchanged across retries even when no ledger entry was
        // committed on the previous attempt: other XP sources may have
        // advanced the global total in the meantime.
        if (completionPlan.beforeCharacterXp == null) {
          completionPlan = completionPlan.copyWith(
            beforeCharacterXp: beforeCharacterXp,
          );
          active = active.copyWith(completionPlan: completionPlan);
          await _persistActiveSession(active);
        }
      },
    );
    final levelUpResult = _levelUpResultForPlan(active, completionPlan);

    final skillAttentionGain = FocusRules.skillImprovementAmount(
      completionPlan.skillXp,
    );
    if (skillAttentionGain > 0) {
      await _attentionService.apply(
        event: AttentionEventEnum.skillProgress,
        delta: skillAttentionGain,
        detail: 'Skill improvement',
        operationKey: 'skill-progress:${active.id}',
        durationSeconds: completionPlan.activeSeconds,
      );
    }

    await _skillRepository.save(
      skill.copyWith(remainderSeconds: completionPlan.remainderSeconds),
    );

    final session = SessionModel(
      id: active.id,
      skillId: active.skillId,
      dayKey: completionPlan.dayKey,
      activity: active.activity,
      startedAt: active.startedAt,
      endedAt: completionPlan.endedAt,
      activeSeconds: completionPlan.activeSeconds,
      weight: completionPlan.appliedWeight,
      skillXp: completionPlan.skillXp,
      characterXp: completionPlan.characterXp,
      skillKindKey: skill.kindKey,
    );
    await _sessionRepository.save(session);

    return SessionCompletion(
      session: session,
      requestedWeight: completionPlan.requestedWeight,
      appliedWeight: completionPlan.appliedWeight,
      completedBlocks: completionPlan.completedBlocks,
      remainderSeconds: completionPlan.remainderSeconds,
      levelUpResult: levelUpResult,
    );
  }

  PointsAwardResult? _levelUpResultForPlan(
    ActiveSkillSession active,
    SessionCompletionPlan plan,
  ) {
    if (plan.characterXp <= 0) return null;

    final beforeXp =
        plan.beforeCharacterXp ?? _recoverBeforeCharacterXp(active.id, plan);
    final afterXp = beforeXp + plan.characterXp;
    final beforeLevel = CharacterCurve.levelFor(beforeXp);
    final afterLevel = CharacterCurve.levelFor(afterXp);
    if (afterLevel <= beforeLevel) return null;

    return PointsAwardResult(
      beforeXp: beforeXp,
      afterXp: afterXp,
      beforeLevel: beforeLevel,
      afterLevel: afterLevel,
      beforePiece: CharacterCurve.pieceFor(beforeLevel),
      afterPiece: CharacterCurve.pieceFor(afterLevel),
      unlockedItems: CharacterUnlockCatalog.unlockedBetween(
        beforeLevel,
        afterLevel,
      ),
      isDuplicate: false,
    );
  }

  /// Backward-compatible recovery for completion plans created before the
  /// beforeCharacterXp snapshot was added. Only ledger entries timestamped at
  /// or before this plan's fixed end time belong to its pre-completion balance.
  /// This excludes unrelated XP earned after an interrupted legacy completion
  /// while subtracting any blocks from this session that were already committed.
  int _recoverBeforeCharacterXp(String sessionId, SessionCompletionPlan plan) {
    var committedSessionXp = 0;
    for (var blockIndex = 0; blockIndex < plan.completedBlocks; blockIndex++) {
      final entry = _pointsRepository.getByIdempotencyKey(
        '$sessionId:$blockIndex',
      );
      if (entry != null && entry.at <= plan.endedAt) {
        committedSessionXp += entry.characterXp;
      }
    }

    var xpAtCompletionTime = 0;
    for (final entry in _pointsRepository.entries) {
      if (entry.at <= plan.endedAt) {
        xpAtCompletionTime += entry.characterXp;
      }
    }

    return (xpAtCompletionTime - committedSessionXp)
        .clamp(0, xpAtCompletionTime)
        .toInt();
  }

  SessionCompletionPlan _buildCompletionPlan({
    required ActiveSkillSession active,
    required SkillModel skill,
    required int weight,
    required int endedAt,
  }) {
    final endedAtDate = DateTime.fromMillisecondsSinceEpoch(
      endedAt,
      isUtc: true,
    );
    final activeSeconds = elapsedSeconds(active);
    final carriedSeconds = active.carrySecondsAtStart + activeSeconds;
    final completedBlocks = carriedSeconds ~/ EconomyConfig.secondsPerPoint;
    final nextRemainder = carriedSeconds % EconomyConfig.secondsPerPoint;
    final dayKey = DayKey.of(endedAtDate);
    final weightedCount = _sessionRepository.countWeightedSessionsForSkillOnDay(
      skill.id,
      dayKey,
    );
    final appliedWeight =
        weight > 1 &&
            (completedBlocks == 0 ||
                weightedCount < EconomyConfig.maxWeightedSessionsPerDay)
        ? weight
        : EconomyConfig.weightTimeOnly;
    final bonusXp = active.activityKey == null
        ? EconomyConfig.activityBonusDefault
        : _preferences.activityBonusXpMap[active.activityKey] ??
              EconomyConfig.activityBonusDefault;
    final characterXpPerBlock = completedBlocks == 0
        ? 0
        : (appliedWeight * EconomyConfig.characterXpFactor).round() + bonusXp;

    return SessionCompletionPlan(
      requestedWeight: weight,
      appliedWeight: appliedWeight,
      completedBlocks: completedBlocks,
      remainderSeconds: nextRemainder,
      dayKey: dayKey,
      endedAt: endedAt,
      activeSeconds: activeSeconds,
      skillXp: completedBlocks * appliedWeight,
      characterXp: completedBlocks * characterXpPerBlock,
      characterXpPerBlock: characterXpPerBlock,
    );
  }

  Future<void> discardActiveSession() => _serialize(() async {
    if (activeSession?.completionPlan != null) {
      throw StateError(
        'A session with a pending completion cannot be discarded.',
      );
    }
    await _clearActiveSession();
  });

  Future<bool> discardActiveSessionIfMatches(String sessionId) =>
      _serialize(() async {
        final active = activeSession;
        if (active == null ||
            active.id != sessionId ||
            active.completionPlan != null) {
          return false;
        }
        await _clearActiveSession();
        return true;
      });

  int previewCharacterXp(ActiveSkillSession session, int elapsedSeconds) {
    final combined = session.carrySecondsAtStart + elapsedSeconds;
    final blocks = combined ~/ EconomyConfig.secondsPerPoint;
    final bonusXp = session.activityKey == null
        ? EconomyConfig.activityBonusDefault
        : _preferences.activityBonusXpMap[session.activityKey] ??
              EconomyConfig.activityBonusDefault;
    final basePerBlock =
        (EconomyConfig.weightTimeOnly * EconomyConfig.characterXpFactor)
            .round() +
        bonusXp;
    return blocks * basePerBlock;
  }

  int skillXpFor(SkillModel skill) =>
      _pointsRepository.sumSkillXpForSkill(skill.id);

  List<SessionModel> historyForSkill(String skillId) =>
      _sessionRepository.getForSkill(skillId);
}
