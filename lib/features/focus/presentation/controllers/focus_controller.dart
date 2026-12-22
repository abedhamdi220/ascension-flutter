import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/data/repositories/attention_repository.dart';
import 'package:life_game/core/data/repositories/progress_repository.dart';
import 'package:life_game/core/data/repositories/spend_item_repository.dart';
import 'package:life_game/core/domain/focus_rules.dart';
import 'package:life_game/core/enums/attention_event_enum.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/attention_record_model.dart';
import 'package:life_game/core/models/progress_model.dart';
import 'package:life_game/core/models/spend_item_model.dart';
import 'package:life_game/core/mixins/safe_notify_mixin.dart';
import 'package:life_game/core/services/attention_service.dart';
import 'package:life_game/core/services/session_notification_service.dart';

enum SpendPauseReason { eyeBreak, manual, targetReached }

@immutable
class ActiveSpendSession {
  const ActiveSpendSession({
    required this.id,
    required this.itemId,
    required this.itemName,
    required this.lossPer10Min,
    required this.startedAt,
    required this.targetSeconds,
    this.accumulatedSeconds = 0,
    this.isPaused = false,
    this.pauseReason,
    this.targetReachedAcknowledged = false,
  });

  final String id;
  final String itemId;
  final String itemName;
  final int lossPer10Min;

  /// Start time of the current running segment (or last pause timestamp).
  final int startedAt;
  final int targetSeconds;

  /// Total active seconds accumulated before the current running segment.
  final int accumulatedSeconds;
  final bool isPaused;
  final SpendPauseReason? pauseReason;
  /// True after the user explicitly chose to continue beyond the target.
  /// Persisted so a route/app restart does not show the same target dialog.
  final bool targetReachedAcknowledged;

  int elapsedSeconds(DateTime now) {
    final raw = isPaused
        ? accumulatedSeconds
        : accumulatedSeconds +
              (() {
                final currentSegment =
                    now.toUtc().millisecondsSinceEpoch - startedAt;
                return currentSegment > 0 ? currentSegment ~/ 1000 : 0;
              })();
    return raw > EconomyConfig.maxSpendSessionSeconds
        ? EconomyConfig.maxSpendSessionSeconds
        : raw;
  }

  int remainingSeconds(DateTime now) {
    final left = targetSeconds - elapsedSeconds(now);
    if (left <= 0) return 0;
    return left > targetSeconds ? targetSeconds : left;
  }

  ActiveSpendSession pauseAt(
    DateTime at, {
    SpendPauseReason reason = SpendPauseReason.eyeBreak,
  }) => ActiveSpendSession(
    id: id,
    itemId: itemId,
    itemName: itemName,
    lossPer10Min: lossPer10Min,
    startedAt: at.toUtc().millisecondsSinceEpoch,
    targetSeconds: targetSeconds,
    accumulatedSeconds: elapsedSeconds(at),
    isPaused: true,
    pauseReason: reason,
    targetReachedAcknowledged: targetReachedAcknowledged,
  );

  ActiveSpendSession resumeAt(DateTime at) => ActiveSpendSession(
    id: id,
    itemId: itemId,
    itemName: itemName,
    lossPer10Min: lossPer10Min,
    startedAt: at.toUtc().millisecondsSinceEpoch,
    targetSeconds: targetSeconds,
    accumulatedSeconds: accumulatedSeconds,
    isPaused: false,
    pauseReason: null,
    targetReachedAcknowledged: targetReachedAcknowledged ||
        pauseReason == SpendPauseReason.targetReached,
  );

  Map<String, Object> toJson() => {
    'id': id,
    'itemId': itemId,
    'itemName': itemName,
    'lossPer10Min': lossPer10Min,
    'startedAt': startedAt,
    'targetSeconds': targetSeconds,
    'accumulatedSeconds': accumulatedSeconds,
    'isPaused': isPaused,
    if (pauseReason != null) 'pauseReason': pauseReason!.name,
    'targetReachedAcknowledged': targetReachedAcknowledged,
  };

  static ActiveSpendSession? tryParse(String? source) {
    if (source == null || source.isEmpty) return null;
    try {
      final value = jsonDecode(source);
      if (value is! Map<String, dynamic>) return null;
      final id = value['id'];
      final itemId = value['itemId'];
      final itemName = value['itemName'];
      final loss = value['lossPer10Min'];
      final startedAt = value['startedAt'];
      final target = value['targetSeconds'];
      final accumulated = value['accumulatedSeconds'] ?? 0;
      final paused = value['isPaused'] ?? false;
      final targetReachedAcknowledged =
          value['targetReachedAcknowledged'] ?? false;
      final rawPauseReason = value['pauseReason'];
      SpendPauseReason? pauseReason;
      if (rawPauseReason is String) {
        for (final candidate in SpendPauseReason.values) {
          if (candidate.name == rawPauseReason) {
            pauseReason = candidate;
            break;
          }
        }
      } else if (paused == true) {
        // Legacy paused sessions could only come from an interrupted Eye Break.
        pauseReason = SpendPauseReason.eyeBreak;
      }
      if (id is! String ||
          itemId is! String ||
          itemName is! String ||
          loss is! int ||
          startedAt is! int ||
          target is! int ||
          accumulated is! int ||
          paused is! bool ||
          targetReachedAcknowledged is! bool ||
          id.trim().isEmpty ||
          itemId.trim().isEmpty ||
          itemName.trim().isEmpty ||
          startedAt <= 0 ||
          loss < EconomyConfig.spendLossMin ||
          loss > EconomyConfig.spendLossMax ||
          target <= 0 ||
          accumulated < 0) {
        return null;
      }
      return ActiveSpendSession(
        id: id,
        itemId: itemId,
        itemName: itemName,
        lossPer10Min: loss,
        startedAt: startedAt,
        targetSeconds: target,
        accumulatedSeconds: accumulated,
        isPaused: paused,
        pauseReason: paused ? pauseReason : null,
        targetReachedAcknowledged: targetReachedAcknowledged,
      );
    } catch (_) {
      return null;
    }
  }
}

@immutable
class ActiveChessSession {
  const ActiveChessSession({
    required this.id,
    required this.mode,
    required this.url,
    required this.startedAt,
    this.pausedAt,
    this.pausedSeconds = 0,
  });

  final String id;
  final String mode; // 'play' or 'study'
  final String url;
  final int startedAt;
  final int? pausedAt;
  final int pausedSeconds;

  bool get isPaused => pausedAt != null;

  String get displayLabel =>
      mode == 'study' ? 'Chess training (Lichess)' : 'Chess play (Chess.com)';

  /// Total active time, excluding explicit pauses and capped by the economy rule.
  int elapsedSeconds(DateTime now) {
    final endMs = pausedAt ?? now.toUtc().millisecondsSinceEpoch;
    final wallSeconds = (endMs - startedAt) ~/ 1000;
    final activeSeconds = wallSeconds - pausedSeconds;
    final nonNegative = activeSeconds > 0 ? activeSeconds : 0;
    return nonNegative > EconomyConfig.maxChessSessionSeconds
        ? EconomyConfig.maxChessSessionSeconds
        : nonNegative;
  }

  /// Wall-clock origin for the currently running segment, suitable for Android Chronometer.
  int get effectiveStartWallMs => startedAt + (pausedSeconds * 1000);

  ActiveChessSession pauseAt(DateTime at) => ActiveChessSession(
    id: id,
    mode: mode,
    url: url,
    startedAt: startedAt,
    pausedAt: at.toUtc().millisecondsSinceEpoch,
    pausedSeconds: pausedSeconds,
  );

  ActiveChessSession resumeAt(DateTime at) {
    final currentPause = pausedAt;
    if (currentPause == null) return this;
    final pauseDuration =
        (at.toUtc().millisecondsSinceEpoch - currentPause) ~/ 1000;
    return ActiveChessSession(
      id: id,
      mode: mode,
      url: url,
      startedAt: startedAt,
      pausedSeconds: pausedSeconds + (pauseDuration > 0 ? pauseDuration : 0),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'mode': mode,
    'url': url,
    'startedAt': startedAt,
    'pausedAt': pausedAt,
    'pausedSeconds': pausedSeconds,
  };

  static ActiveChessSession? tryParse(String? source) {
    if (source == null || source.isEmpty) return null;
    try {
      final value = jsonDecode(source);
      if (value is! Map<String, dynamic>) return null;
      final id = value['id'];
      final mode = value['mode'];
      final url = value['url'];
      final startedAt = value['startedAt'];
      final pausedAt = value['pausedAt'];
      final pausedSeconds = value['pausedSeconds'] ?? 0;
      if (id is! String ||
          mode is! String ||
          url is! String ||
          startedAt is! int ||
          (pausedAt != null && pausedAt is! int) ||
          pausedSeconds is! int ||
          id.trim().isEmpty ||
          (mode != 'play' && mode != 'study') ||
          url.trim().isEmpty ||
          startedAt <= 0 ||
          pausedSeconds < 0 ||
          (pausedAt != null && pausedAt < startedAt) ||
          (pausedAt != null &&
              pausedSeconds > ((pausedAt - startedAt) ~/ 1000))) {
        return null;
      }
      return ActiveChessSession(
        id: id,
        mode: mode,
        url: url,
        startedAt: startedAt,
        pausedAt: pausedAt as int?,
        pausedSeconds: pausedSeconds,
      );
    } catch (_) {
      return null;
    }
  }
}

@immutable
class FocusRecoveryOutcome {
  const FocusRecoveryOutcome({
    required this.score,
    required this.addedSeconds,
    required this.accumulatedSeconds,
    required this.thresholdSeconds,
    required this.rewardsEarned,
    required this.attentionBefore,
    required this.attentionAfter,
    this.result,
  });

  final int score;
  final int addedSeconds;
  final int accumulatedSeconds;
  final int thresholdSeconds;
  final int rewardsEarned;
  final double attentionBefore;
  final double attentionAfter;
  final AttentionApplyResult? result;

  bool get earnedReward => rewardsEarned > 0 && result != null;
}

/// Coordinates the Focus feature. Persistence rules remain in repositories
/// and domain services; this controller only orchestrates user actions.
class FocusController extends ChangeNotifier with SafeNotifyMixin {
  FocusController({
    required this._attentionService,
    required this._attentionRepository,
    required this._progressRepository,
    required this._spendItemRepository,
    required PreferencesManager preferences,
    required this._clock,
    required this._idGenerator,
    this._sessionNotifications,
  }) : _preferences = preferences,
       _activeSpendSession = ActiveSpendSession.tryParse(
         preferences.activeSpendSession,
       ),
       _activeChessSession = ActiveChessSession.tryParse(
         preferences.activeChessSession,
       ) {
    _attentionSubscription = _attentionRepository.watchChanges().listen((_) {
      notifyListeners();
    });
    _progressSubscription = _progressRepository.watchCurrent().listen((_) {
      notifyListeners();
    });
    _spendSubscription = _spendItemRepository.watchChanges().listen((_) {
      notifyListeners();
    });
  }

  final AttentionService _attentionService;
  final AttentionRepository _attentionRepository;
  final ProgressRepository _progressRepository;
  final SpendItemRepository _spendItemRepository;
  final PreferencesManager _preferences;
  final GuardedClock _clock;
  final IdGenerator _idGenerator;
  final SessionNotificationService? _sessionNotifications;

  late final StreamSubscription<void> _attentionSubscription;
  late final StreamSubscription<ProgressModel?> _progressSubscription;
  late final StreamSubscription<void> _spendSubscription;

  ActiveSpendSession? _activeSpendSession;
  ActiveChessSession? _activeChessSession;
  bool _isBusy = false;

  List<SpendItemModel> get activities => _spendItemRepository.getActive();
  List<AttentionRecordModel> get history => _attentionRepository.getAll();
  ActiveSpendSession? get activeSpendSession => _activeSpendSession;
  ActiveChessSession? get activeChessSession => _activeChessSession;
  bool get isBusy => _isBusy;

  double get attention =>
      _progressRepository.getCurrent()?.attention ??
      EconomyConfig.initialAttention;

  int get displayedAttention => attention.floor();
  int get recoverGamesToday => _attentionService.recoverGamesToday;
  int get recoverGamesRemaining => _attentionService.recoverGamesRemaining;
  int get brainGameAccumulatedSeconds =>
      _preferences.brainGameAccumulatedSeconds;
  int get chessAccumulatedSeconds => _preferences.chessAccumulatedSeconds;

  Future<List<AttentionApplyResult>> applyDailyDecayIfDue() =>
      _attentionService.applyDailyDecayIfDue();

  Future<void> startSpend({
    required SpendItemModel item,
    required int targetSeconds,
  }) async {
    if (_isBusy) throw StateError('A Focus operation is already running.');
    if (_activeSpendSession != null) {
      throw StateError('Finish or discard the active Spend session first.');
    }
    if (targetSeconds <= 0) {
      throw ArgumentError('Choose a valid Spend duration.');
    }

    // The sheet may remain open while Settings archives or edits an activity.
    // Resolve the current record by ID so a stale selection cannot start an
    // archived activity or snapshot outdated name/loss values.
    final currentItem = _spendItemRepository.getById(item.id);
    if (currentItem == null || currentItem.archived) {
      throw StateError('The selected Spend activity is no longer available.');
    }
    if (currentItem.name.trim().isEmpty ||
        currentItem.lossPer10Min < EconomyConfig.spendLossMin ||
        currentItem.lossPer10Min > EconomyConfig.spendLossMax) {
      throw StateError('The selected Spend activity contains invalid data.');
    }

    _isBusy = true;
    notifyListeners();
    try {
      final startedAt = _clock.stamp().toUtc().millisecondsSinceEpoch;
      final session = ActiveSpendSession(
        id: _idGenerator.next(),
        itemId: currentItem.id,
        itemName: currentItem.name,
        lossPer10Min: currentItem.lossPer10Min,
        startedAt: startedAt,
        targetSeconds: targetSeconds,
      );
      await _preferences.setActiveSpendSession(jsonEncode(session.toJson()));
      _activeSpendSession = session;
      final notifications = _sessionNotifications;
      if (notifications != null) {
        await Future.wait<void>([
          notifications.scheduleSpendTarget(
            sessionId: session.id,
            delaySeconds: targetSeconds,
            itemName: currentItem.name,
          ),
          notifications.scheduleSpendCap(
            sessionId: session.id,
            delaySeconds: EconomyConfig.maxSpendSessionSeconds,
            itemName: currentItem.name,
          ),
          notifications.showSpendLiveTimer(
            sessionId: session.id,
            itemName: currentItem.name,
            whenWallMs: startedAt + (targetSeconds * 1000),
            countDown: true,
          ),
        ]);
      }
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Pauses only the active-time accounting for an Eye Break. Spend has no
  /// user-facing pause control; the reason is internal to the eye-rest flow.
  Future<bool> pauseSpendSessionIfRunning({
    SpendPauseReason reason = SpendPauseReason.eyeBreak,
    String? expectedSessionId,
  }) async {
    final session = _activeSpendSession;
    if (_isBusy || session == null || session.isPaused) return false;
    if (expectedSessionId != null && session.id != expectedSessionId) {
      return false;
    }

    _isBusy = true;
    notifyListeners();
    try {
      final paused = session.pauseAt(_clock.stamp(), reason: reason);
      await _preferences.setActiveSpendSession(jsonEncode(paused.toJson()));
      _activeSpendSession = paused;
      final notifications = _sessionNotifications;
      if (notifications != null) {
        await Future.wait<void>([
          notifications.cancelSpendTarget(sessionId: session.id),
          notifications.cancelSpendCap(sessionId: session.id),
          notifications.cancelSpendLiveTimer(sessionId: session.id),
        ]);
      }
      return true;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Resumes an Eye-Break-paused Spend session only when it is still the same
  /// session. This prevents a delayed overlay callback resuming a newer run.
  Future<bool> resumeSpendSessionIfPaused({
    required String expectedSessionId,
  }) async {
    final session = _activeSpendSession;
    if (_isBusy ||
        session == null ||
        session.id != expectedSessionId ||
        !session.isPaused) {
      return false;
    }

    _isBusy = true;
    notifyListeners();
    try {
      final resumed = session.resumeAt(_clock.stamp());
      await _preferences.setActiveSpendSession(jsonEncode(resumed.toJson()));
      _activeSpendSession = resumed;
      final notifications = _sessionNotifications;
      if (notifications != null) {
        final now = _clock.now();
        final elapsedSeconds = resumed.elapsedSeconds(now);
        final capRemaining =
            EconomyConfig.maxSpendSessionSeconds - elapsedSeconds;
        final operations = <Future<void>>[
          notifications.scheduleSpendCap(
            sessionId: resumed.id,
            delaySeconds: capRemaining < 0 ? 0 : capRemaining,
            itemName: resumed.itemName,
          ),
        ];
        if (!resumed.targetReachedAcknowledged) {
          final remaining = resumed.remainingSeconds(now);
          operations.add(
            notifications.scheduleSpendTarget(
              sessionId: resumed.id,
              delaySeconds: remaining,
              itemName: resumed.itemName,
            ),
          );
        } else {
          operations.add(
            notifications.cancelSpendTarget(sessionId: resumed.id),
          );
        }
        if (elapsedSeconds < EconomyConfig.maxSpendSessionSeconds) {
          final nowWallMs = now.toUtc().millisecondsSinceEpoch;
          final isCountingDown =
              !resumed.targetReachedAcknowledged &&
              resumed.remainingSeconds(now) > 0;
          final whenWallMs = isCountingDown
              ? nowWallMs + (resumed.remainingSeconds(now) * 1000)
              : nowWallMs - (elapsedSeconds * 1000);
          operations.add(
            notifications.showSpendLiveTimer(
              sessionId: resumed.id,
              itemName: resumed.itemName,
              whenWallMs: whenWallMs,
              countDown: isCountingDown,
            ),
          );
        } else {
          operations.add(
            notifications.cancelSpendLiveTimer(sessionId: resumed.id),
          );
        }
        await Future.wait<void>(operations);
      }
      return true;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<AttentionApplyResult> finishSpend({String? expectedSessionId}) async {
    final session = _activeSpendSession;
    if (session == null ||
        (expectedSessionId != null && session.id != expectedSessionId)) {
      throw StateError('The Spend session is no longer active.');
    }
    if (_isBusy) throw StateError('A Focus operation is already running.');
    _isBusy = true;
    notifyListeners();
    try {
      final endedAt = _clock.stamp();
      final elapsedSeconds = session.elapsedSeconds(endedAt);
      if (elapsedSeconds <= 0) {
        throw StateError('Spend session must run for at least one second.');
      }
      final loss = FocusRules.spendLoss(
        lossPer10Min: session.lossPer10Min,
        durationSeconds: elapsedSeconds,
      );
      final operationKey = 'spend:${session.id}';
      final previouslyCommitted = _attentionRepository.getByOperationKey(
        operationKey,
      );
      final result = await _attentionService.apply(
        event: AttentionEventEnum.spend,
        delta: previouslyCommitted?.delta ?? -loss,
        detail: session.itemName,
        operationKey: operationKey,
        durationSeconds: previouslyCommitted?.durationSeconds ?? elapsedSeconds,
      );
      // Clear only after the event was committed. A retry is idempotent if
      // SharedPreferences cleanup failed after the Hive writes succeeded.
      await _preferences.clearActiveSpendSession();
      _activeSpendSession = null;
      final notifications = _sessionNotifications;
      if (notifications != null) {
        await Future.wait<void>([
          notifications.cancelSpendTarget(sessionId: session.id),
          notifications.cancelSpendCap(sessionId: session.id),
          notifications.cancelSpendLiveTimer(sessionId: session.id),
        ]);
      }
      return result;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> discardSpend() async {
    if (_isBusy) return;
    final session = _activeSpendSession;
    _isBusy = true;
    notifyListeners();
    try {
      await _preferences.clearActiveSpendSession();
      _activeSpendSession = null;
      final notifications = _sessionNotifications;
      if (notifications != null && session != null) {
        await Future.wait<void>([
          notifications.cancelSpendTarget(sessionId: session.id),
          notifications.cancelSpendCap(sessionId: session.id),
          notifications.cancelSpendLiveTimer(sessionId: session.id),
        ]);
      }
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Records the start of an external chess session (Play or Lichess study).
  Future<void> startChessSession({
    required String mode,
    required String url,
  }) async {
    if (mode != 'play' && mode != 'study') {
      throw ArgumentError.value(mode, 'mode', 'must be "play" or "study"');
    }
    final startedAt = _clock.stamp().toUtc().millisecondsSinceEpoch;
    final session = ActiveChessSession(
      id: _idGenerator.next(),
      mode: mode,
      url: url,
      startedAt: startedAt,
    );
    await _preferences.setActiveChessSession(jsonEncode(session.toJson()));
    _activeChessSession = session;
    final notifications = _sessionNotifications;
    if (notifications != null) {
      await Future.wait<void>([
        notifications.scheduleChessCheckIn(
          sessionId: session.id,
          delaySeconds: EconomyConfig.chessCheckInSeconds,
        ),
        notifications.scheduleChessCap(
          sessionId: session.id,
          delaySeconds: EconomyConfig.maxChessSessionSeconds,
        ),
        notifications.showChessLiveTimer(
          sessionId: session.id,
          startedAtWallMs: startedAt,
        ),
      ]);
    }
    notifyListeners();
  }

  /// Pauses chess time without discarding the session or its earned-time ledger.
  /// The expected ID makes a delayed notification action harmless after replacement.
  Future<bool> pauseChessSessionIfRunning({
    required String expectedSessionId,
  }) async {
    final session = _activeChessSession;
    if (_isBusy ||
        session == null ||
        session.id != expectedSessionId ||
        session.isPaused) {
      return false;
    }

    _isBusy = true;
    notifyListeners();
    try {
      final pausedAt = _clock.stamp();
      final paused = session.pauseAt(pausedAt);
      await _preferences.setActiveChessSession(jsonEncode(paused.toJson()));
      _activeChessSession = paused;
      final notifications = _sessionNotifications;
      if (notifications != null) {
        await Future.wait<void>([
          // Remove the one-shot check-in when the session is paused, including
          // an already delivered notification. Resume schedules it again only
          // while active elapsed time is still below the 30-minute threshold.
          notifications.cancelChessCheckIn(sessionId: session.id),
          notifications.cancelChessCap(sessionId: session.id),
          notifications.cancelChessLiveTimer(sessionId: session.id),
        ]);
      }
      return true;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Resumes only the same paused chess session and restores its remaining alarms.
  Future<bool> resumeChessSessionIfPaused({
    required String expectedSessionId,
  }) async {
    final session = _activeChessSession;
    if (_isBusy ||
        session == null ||
        session.id != expectedSessionId ||
        !session.isPaused) {
      return false;
    }
    if (session.elapsedSeconds(_clock.now()) >=
        EconomyConfig.maxChessSessionSeconds) {
      return false;
    }

    _isBusy = true;
    notifyListeners();
    try {
      final resumed = session.resumeAt(_clock.stamp());
      await _preferences.setActiveChessSession(jsonEncode(resumed.toJson()));
      _activeChessSession = resumed;
      final notifications = _sessionNotifications;
      if (notifications != null) {
        final now = _clock.now();
        final elapsed = resumed.elapsedSeconds(now);
        final checkInRemaining = EconomyConfig.chessCheckInSeconds - elapsed;
        final capRemaining = EconomyConfig.maxChessSessionSeconds - elapsed;
        final operations = <Future<void>>[
          notifications.scheduleChessCap(
            sessionId: resumed.id,
            delaySeconds: capRemaining > 0 ? capRemaining : 0,
          ),
          notifications.showChessLiveTimer(
            sessionId: resumed.id,
            startedAtWallMs: resumed.effectiveStartWallMs,
          ),
        ];
        // Do not re-emit the one-shot check-in after the user has already
        // crossed its active-time threshold and paused/resumed the session.
        if (elapsed < EconomyConfig.chessCheckInSeconds) {
          operations.add(
            notifications.scheduleChessCheckIn(
              sessionId: resumed.id,
              delaySeconds: checkInRemaining > 0 ? checkInRemaining : 0,
            ),
          );
        }
        await Future.wait<void>(operations);
      }
      return true;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Finishes the active chess session, accumulates its duration toward the
  /// 10-minute (+10% focus) rule, and awards focus for each full 10 minutes.
  Future<FocusRecoveryOutcome> finishChessSession({String? expectedSessionId}) async {
    final session = _activeChessSession;
    if (session == null ||
        (expectedSessionId != null && session.id != expectedSessionId)) {
      throw StateError('The chess session is no longer active.');
    }
    if (_isBusy) throw StateError('A Focus operation is already running.');
    _isBusy = true;
    notifyListeners();
    try {
      final elapsedSeconds = session.elapsedSeconds(_clock.stamp());
      final calc = FocusRules.accumulateTimeReward(
        currentSeconds: _preferences.chessAccumulatedSeconds,
        addedSeconds: elapsedSeconds,
        thresholdSeconds: EconomyConfig.chessThresholdSeconds,
        gainPerThreshold: EconomyConfig.chessAttentionGain,
      );

      final before = attention;
      AttentionApplyResult? result;
      if (calc.rewardsEarned > 0) {
        result = await _attentionService.apply(
          event: AttentionEventEnum.recover,
          delta: calc.attentionGain,
          detail: session.displayLabel,
          operationKey: 'recover:chess:${session.id}',
          durationSeconds: elapsedSeconds,
          score: 100,
        );
      }

      await _preferences.setChessAccumulatedSeconds(calc.remainingSeconds);
      await _preferences.clearActiveChessSession();
      _activeChessSession = null;
      final notifications = _sessionNotifications;
      if (notifications != null) {
        await Future.wait<void>([
          notifications.cancelChessCheckIn(sessionId: session.id),
          notifications.cancelChessCap(sessionId: session.id),
          notifications.cancelChessLiveTimer(sessionId: session.id),
        ]);
      }

      return FocusRecoveryOutcome(
        score: 100,
        addedSeconds: elapsedSeconds,
        accumulatedSeconds: calc.remainingSeconds,
        thresholdSeconds: EconomyConfig.chessThresholdSeconds,
        rewardsEarned: calc.rewardsEarned,
        attentionBefore: result?.before ?? before,
        attentionAfter: result?.after ?? before,
        result: result,
      );
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> discardChessSession() async {
    if (_isBusy) return;
    final session = _activeChessSession;
    _isBusy = true;
    notifyListeners();
    try {
      await _preferences.clearActiveChessSession();
      _activeChessSession = null;
      final notifications = _sessionNotifications;
      if (notifications != null && session != null) {
        await Future.wait<void>([
          notifications.cancelChessCheckIn(sessionId: session.id),
          notifications.cancelChessCap(sessionId: session.id),
          notifications.cancelChessLiveTimer(sessionId: session.id),
        ]);
      }
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Rule 1: 5 minutes playing Schulte table or Stroop effect = +10% focus.
  Future<FocusRecoveryOutcome> finishSchulte({
    required int elapsedSeconds,
    String? operationKey,
  }) async {
    final score = FocusRules.schulteScore(elapsedSeconds: elapsedSeconds);
    return _applyTimeBasedBrainGameRecovery(
      score: score,
      elapsedSeconds: elapsedSeconds,
      detail: 'Schulte table',
      operationKey: operationKey ?? 'recover:schulte:${_idGenerator.next()}',
    );
  }

  /// Rule 1: 5 minutes playing Stroop effect or Schulte table = +10% focus.
  Future<FocusRecoveryOutcome> finishStroop({
    required int correctAnswers,
    required int totalRounds,
    required int averageMilliseconds,
    required int elapsedSeconds,
    String? operationKey,
  }) async {
    final score = FocusRules.stroopScore(
      correctAnswers: correctAnswers,
      totalRounds: totalRounds,
      averageMilliseconds: averageMilliseconds,
    );
    return _applyTimeBasedBrainGameRecovery(
      score: score,
      elapsedSeconds: elapsedSeconds,
      detail: 'Stroop effect',
      operationKey: operationKey ?? 'recover:stroop:${_idGenerator.next()}',
    );
  }

  Future<FocusRecoveryOutcome> _applyTimeBasedBrainGameRecovery({
    required int score,
    required int elapsedSeconds,
    required String detail,
    required String operationKey,
  }) async {
    if (_isBusy) throw StateError('A Focus operation is already running.');
    _isBusy = true;
    notifyListeners();
    try {
      final safeElapsed = elapsedSeconds < 0 ? 0 : elapsedSeconds;
      final calc = FocusRules.accumulateTimeReward(
        currentSeconds: _preferences.brainGameAccumulatedSeconds,
        addedSeconds: safeElapsed,
        thresholdSeconds: EconomyConfig.brainGameThresholdSeconds,
        gainPerThreshold: EconomyConfig.brainGameAttentionGain,
      );

      final before = attention;
      AttentionApplyResult? result;
      if (calc.rewardsEarned > 0) {
        result = await _attentionService.apply(
          event: AttentionEventEnum.recover,
          delta: calc.attentionGain,
          detail: detail,
          operationKey: operationKey,
          durationSeconds: safeElapsed,
          score: score,
        );
      }

      await _preferences.setBrainGameAccumulatedSeconds(calc.remainingSeconds);

      return FocusRecoveryOutcome(
        score: score,
        addedSeconds: safeElapsed,
        accumulatedSeconds: calc.remainingSeconds,
        thresholdSeconds: EconomyConfig.brainGameThresholdSeconds,
        rewardsEarned: calc.rewardsEarned,
        attentionBefore: result?.before ?? before,
        attentionAfter: result?.after ?? before,
        result: result,
      );
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    unawaited(_attentionSubscription.cancel());
    unawaited(_progressSubscription.cancel());
    unawaited(_spendSubscription.cancel());
    super.dispose();
  }
}
