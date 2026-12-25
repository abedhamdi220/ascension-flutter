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
    targetReachedAcknowledged:
        targetReachedAcknowledged ||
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
          url !=
              (mode == 'play'
                  ? EconomyConfig.chessPlayUrl
                  : EconomyConfig.lichessStudyUrl) ||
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

/// Durable journal written before finishing a chess session so a crash or
/// process kill between reward application, accumulator update, and session
/// clearing never double-counts or loses remaining seconds on retry.
@immutable
class ChessCompletionReceipt {
  const ChessCompletionReceipt({
    required this.sessionId,
    required this.displayLabel,
    required this.elapsedSeconds,
    required this.rewardsEarned,
    required this.attentionGain,
    required this.remainingSeconds,
    required this.attentionBefore,
    this.attentionAfter,
    this.rewardApplied = false,
    this.accumulatorSaved = false,
    this.sessionCleared = false,
  });

  final String sessionId;
  final String displayLabel;
  final int elapsedSeconds;
  final int rewardsEarned;
  final double attentionGain;
  final int remainingSeconds;
  final double attentionBefore;
  final double? attentionAfter;
  final bool rewardApplied;
  final bool accumulatorSaved;
  final bool sessionCleared;

  ChessCompletionReceipt copyWith({
    double? attentionAfter,
    bool? rewardApplied,
    bool? accumulatorSaved,
    bool? sessionCleared,
  }) => ChessCompletionReceipt(
    sessionId: sessionId,
    displayLabel: displayLabel,
    elapsedSeconds: elapsedSeconds,
    rewardsEarned: rewardsEarned,
    attentionGain: attentionGain,
    remainingSeconds: remainingSeconds,
    attentionBefore: attentionBefore,
    attentionAfter: attentionAfter ?? this.attentionAfter,
    rewardApplied: rewardApplied ?? this.rewardApplied,
    accumulatorSaved: accumulatorSaved ?? this.accumulatorSaved,
    sessionCleared: sessionCleared ?? this.sessionCleared,
  );

  Map<String, Object?> toJson() => {
    'sessionId': sessionId,
    'displayLabel': displayLabel,
    'elapsedSeconds': elapsedSeconds,
    'rewardsEarned': rewardsEarned,
    'attentionGain': attentionGain,
    'remainingSeconds': remainingSeconds,
    'attentionBefore': attentionBefore,
    'attentionAfter': attentionAfter,
    'rewardApplied': rewardApplied,
    'accumulatorSaved': accumulatorSaved,
    'sessionCleared': sessionCleared,
  };

  static ChessCompletionReceipt? tryParse(String? source) {
    if (source == null || source.isEmpty) return null;
    try {
      final value = jsonDecode(source);
      if (value is! Map<String, dynamic>) return null;
      final sessionId = value['sessionId'];
      final displayLabel = value['displayLabel'];
      final elapsedSeconds = value['elapsedSeconds'];
      final rewardsEarned = value['rewardsEarned'];
      final attentionGain = value['attentionGain'];
      final remainingSeconds = value['remainingSeconds'];
      final attentionBefore = value['attentionBefore'];
      final attentionAfter = value['attentionAfter'];
      final rewardApplied = value['rewardApplied'] ?? false;
      final accumulatorSaved = value['accumulatorSaved'] ?? false;
      final sessionCleared = value['sessionCleared'] ?? false;
      if (sessionId is! String ||
          sessionId.trim().isEmpty ||
          displayLabel is! String ||
          elapsedSeconds is! int ||
          elapsedSeconds < 0 ||
          rewardsEarned is! int ||
          rewardsEarned < 0 ||
          attentionGain is! num ||
          !attentionGain.toDouble().isFinite ||
          attentionGain < 0 ||
          remainingSeconds is! int ||
          remainingSeconds < 0 ||
          remainingSeconds >= EconomyConfig.chessThresholdSeconds ||
          attentionBefore is! num ||
          !attentionBefore.toDouble().isFinite ||
          attentionBefore < 0 ||
          attentionBefore > 100 ||
          (attentionAfter != null &&
              (attentionAfter is! num ||
                  !attentionAfter.toDouble().isFinite ||
                  attentionAfter < 0 ||
                  attentionAfter > 100)) ||
          rewardApplied is! bool ||
          accumulatorSaved is! bool ||
          sessionCleared is! bool ||
          (rewardsEarned == 0 &&
              (!rewardApplied ||
                  attentionAfter != null ||
                  attentionGain != 0)) ||
          (rewardsEarned > 0 &&
              (attentionGain !=
                      rewardsEarned * EconomyConfig.chessAttentionGain ||
                  rewardApplied != (attentionAfter != null))) ||
          (rewardsEarned * EconomyConfig.chessThresholdSeconds +
                  remainingSeconds -
                  elapsedSeconds <
              0) ||
          (rewardsEarned * EconomyConfig.chessThresholdSeconds +
                  remainingSeconds -
                  elapsedSeconds >=
              EconomyConfig.chessThresholdSeconds) ||
          (sessionCleared && (!accumulatorSaved || !rewardApplied))) {
        return null;
      }
      return ChessCompletionReceipt(
        sessionId: sessionId,
        displayLabel: displayLabel,
        elapsedSeconds: elapsedSeconds,
        rewardsEarned: rewardsEarned,
        attentionGain: attentionGain.toDouble(),
        remainingSeconds: remainingSeconds,
        attentionBefore: attentionBefore.toDouble(),
        attentionAfter: attentionAfter?.toDouble(),
        rewardApplied: rewardApplied,
        accumulatorSaved: accumulatorSaved,
        sessionCleared: sessionCleared,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Durable journal for Schulte and Stroop completion. The operation key is
/// generated once per game cycle by the owning screen and is reused on retry.
/// Keeping the final receipt also makes a repeated finish call idempotent until
/// the next game completion replaces it.
@immutable
class BrainGameCompletionReceipt {
  const BrainGameCompletionReceipt({
    required this.operationKey,
    required this.detail,
    required this.score,
    required this.elapsedSeconds,
    required this.rewardsEarned,
    required this.attentionGain,
    required this.remainingSeconds,
    required this.attentionBefore,
    this.attentionAfter,
    this.rewardApplied = false,
    this.accumulatorSaved = false,
  });

  final String operationKey;
  final String detail;
  final int score;
  final int elapsedSeconds;
  final int rewardsEarned;
  final double attentionGain;
  final int remainingSeconds;
  final double attentionBefore;
  final double? attentionAfter;
  final bool rewardApplied;
  final bool accumulatorSaved;

  bool get isComplete => rewardApplied && accumulatorSaved;

  BrainGameCompletionReceipt copyWith({
    double? attentionAfter,
    bool? rewardApplied,
    bool? accumulatorSaved,
  }) => BrainGameCompletionReceipt(
    operationKey: operationKey,
    detail: detail,
    score: score,
    elapsedSeconds: elapsedSeconds,
    rewardsEarned: rewardsEarned,
    attentionGain: attentionGain,
    remainingSeconds: remainingSeconds,
    attentionBefore: attentionBefore,
    attentionAfter: attentionAfter ?? this.attentionAfter,
    rewardApplied: rewardApplied ?? this.rewardApplied,
    accumulatorSaved: accumulatorSaved ?? this.accumulatorSaved,
  );

  Map<String, Object?> toJson() => {
    'operationKey': operationKey,
    'detail': detail,
    'score': score,
    'elapsedSeconds': elapsedSeconds,
    'rewardsEarned': rewardsEarned,
    'attentionGain': attentionGain,
    'remainingSeconds': remainingSeconds,
    'attentionBefore': attentionBefore,
    'attentionAfter': attentionAfter,
    'rewardApplied': rewardApplied,
    'accumulatorSaved': accumulatorSaved,
  };

  static BrainGameCompletionReceipt? tryParse(String? source) {
    if (source == null || source.trim().isEmpty) return null;
    try {
      final value = jsonDecode(source);
      if (value is! Map<String, dynamic>) return null;
      final operationKey = value['operationKey'];
      final detail = value['detail'];
      final score = value['score'];
      final elapsedSeconds = value['elapsedSeconds'];
      final rewardsEarned = value['rewardsEarned'];
      final attentionGain = value['attentionGain'];
      final remainingSeconds = value['remainingSeconds'];
      final attentionBefore = value['attentionBefore'];
      final attentionAfter = value['attentionAfter'];
      final rewardApplied = value['rewardApplied'];
      final accumulatorSaved = value['accumulatorSaved'];
      if (operationKey is! String ||
          operationKey.trim().isEmpty ||
          (detail != 'Schulte table' && detail != 'Stroop effect') ||
          score is! int ||
          score < 0 ||
          score > 100 ||
          elapsedSeconds is! int ||
          elapsedSeconds < 0 ||
          rewardsEarned is! int ||
          rewardsEarned < 0 ||
          attentionGain is! num ||
          !attentionGain.toDouble().isFinite ||
          attentionGain < 0 ||
          remainingSeconds is! int ||
          remainingSeconds < 0 ||
          remainingSeconds >= EconomyConfig.brainGameThresholdSeconds ||
          attentionBefore is! num ||
          !attentionBefore.toDouble().isFinite ||
          attentionBefore < 0 ||
          attentionBefore > 100 ||
          (attentionAfter != null &&
              (attentionAfter is! num ||
                  !attentionAfter.toDouble().isFinite ||
                  attentionAfter < 0 ||
                  attentionAfter > 100)) ||
          rewardApplied is! bool ||
          accumulatorSaved is! bool ||
          (rewardsEarned == 0 &&
              (!rewardApplied ||
                  attentionAfter != null ||
                  attentionGain != 0)) ||
          (rewardsEarned > 0 &&
              (attentionGain !=
                      rewardsEarned * EconomyConfig.brainGameAttentionGain ||
                  rewardApplied != (attentionAfter != null))) ||
          (rewardsEarned * EconomyConfig.brainGameThresholdSeconds +
                  remainingSeconds -
                  elapsedSeconds <
              0) ||
          (rewardsEarned * EconomyConfig.brainGameThresholdSeconds +
                  remainingSeconds -
                  elapsedSeconds >=
              EconomyConfig.brainGameThresholdSeconds) ||
          (accumulatorSaved && !rewardApplied)) {
        return null;
      }
      return BrainGameCompletionReceipt(
        operationKey: operationKey,
        detail: detail as String,
        score: score,
        elapsedSeconds: elapsedSeconds,
        rewardsEarned: rewardsEarned,
        attentionGain: attentionGain.toDouble(),
        remainingSeconds: remainingSeconds,
        attentionBefore: attentionBefore.toDouble(),
        attentionAfter: attentionAfter?.toDouble(),
        rewardApplied: rewardApplied,
        accumulatorSaved: accumulatorSaved,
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

  // A recovered receipt may not have an in-memory AttentionApplyResult even
  // though the durable operation was already committed before process death.
  bool get earnedReward => rewardsEarned > 0;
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
  bool _brainGameBusy = false;
  final Map<Completer<void>, VoidCallback> _pendingBrainGameWaiters = {};
  Future<void> _brainGameMutationTail = Future<void>.value();
  bool _notificationSyncPending = false;

  List<SpendItemModel> get activities => _spendItemRepository.getActive();
  List<AttentionRecordModel> get history => _attentionRepository.getAll();
  ActiveSpendSession? get activeSpendSession => _activeSpendSession;
  ActiveChessSession? get activeChessSession => _activeChessSession;
  bool get isBusy => _isBusy || _brainGameBusy;

  /// True when a durable Focus mutation succeeded but one or more Android
  /// notification operations did not. MainShell retries full-state reconcile.
  bool get notificationSyncPending => _notificationSyncPending;

  /// Called only after MainShell's full native-state reconciliation succeeds.
  void markNotificationSyncReconciled() {
    if (!_notificationSyncPending) return;
    _notificationSyncPending = false;
    notifyListeners();
  }

  Future<bool> _syncNotifications(Iterable<Future<bool>> operations) async {
    try {
      final results = await Future.wait<bool>(operations);
      final succeeded = results.every((result) => result);
      if (!succeeded) _notificationSyncPending = true;
      return succeeded;
    } catch (error, stackTrace) {
      _notificationSyncPending = true;
      debugPrint(
        'Focus notification synchronization failed: $error\n$stackTrace',
      );
      return false;
    }
  }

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
    if (isBusy) throw StateError('A Focus operation is already running.');
    final storedSpend = _preferences.activeSpendSession;
    if (_activeSpendSession != null ||
        (storedSpend != null &&
            storedSpend.trim().isNotEmpty &&
            ActiveSpendSession.tryParse(storedSpend) == null)) {
      throw StateError(
        'A saved Spend session exists or is corrupted. Recover or clear it before starting another session.',
      );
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
        await _syncNotifications([
          notifications.scheduleSpendTarget(
            sessionId: session.id,
            delaySeconds: targetSeconds,
            itemName: currentItem.name,
            capDelaySeconds: EconomyConfig.maxSpendSessionSeconds,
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
    if (isBusy || session == null || session.isPaused) return false;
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
        final targetPrecedesSessionCap =
            session.targetSeconds < EconomyConfig.maxSpendSessionSeconds;
        if (reason == SpendPauseReason.targetReached &&
            targetPrecedesSessionCap) {
          // The local one-second timer may reach the target before Android's
          // scheduled alarm is delivered. Ask Android to deliver the same
          // session-owned notification now; native delivery is idempotent if
          // AlarmManager already posted it while the app was backgrounded.
          await _syncNotifications([
            notifications.notifySpendTargetReached(
              sessionId: session.id,
              itemName: session.itemName,
            ),
            notifications.cancelSpendCap(sessionId: session.id),
            notifications.cancelSpendLiveTimer(sessionId: session.id),
          ]);
        } else if (reason == SpendPauseReason.targetReached) {
          // When the chosen target is the hard four-hour cap, the cap alert is
          // the completion alert. Deliver it now rather than leaving an alarm
          // that could be discarded by paused-session reconciliation.
          await _syncNotifications([
            notifications.cancelSpendTarget(sessionId: session.id),
            notifications.scheduleSpendCap(
              sessionId: session.id,
              delaySeconds: 0,
              itemName: session.itemName,
            ),
            notifications.cancelSpendLiveTimer(sessionId: session.id),
          ]);
        } else {
          await _syncNotifications([
            notifications.cancelSpendTarget(sessionId: session.id),
            notifications.cancelSpendCap(sessionId: session.id),
            notifications.cancelSpendLiveTimer(sessionId: session.id),
          ]);
        }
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
    if (isBusy ||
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
        final operations = <Future<bool>>[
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
              capDelaySeconds: capRemaining > 0 ? capRemaining : 0,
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
        await _syncNotifications(operations);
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
    if (isBusy) throw StateError('A Focus operation is already running.');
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
        await _syncNotifications([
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
    if (isBusy) return;
    final session = _activeSpendSession;
    _isBusy = true;
    notifyListeners();
    try {
      await _preferences.clearActiveSpendSession();
      _activeSpendSession = null;
      final notifications = _sessionNotifications;
      if (notifications != null && session != null) {
        await _syncNotifications([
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
  /// Guarded by [isBusy] and existing session checks so concurrent starts
  /// cannot overwrite an active chess run.
  Future<ActiveChessSession> startChessSession({
    required String mode,
    required String url,
  }) async {
    if (mode != 'play' && mode != 'study') {
      throw ArgumentError.value(mode, 'mode', 'must be "play" or "study"');
    }
    if (isBusy) {
      throw StateError('A Focus operation is already running.');
    }
    final storedChess = _preferences.activeChessSession;
    final parsedStoredChess = ActiveChessSession.tryParse(storedChess);
    if (_activeChessSession != null ||
        parsedStoredChess != null ||
        (storedChess != null && storedChess.trim().isNotEmpty)) {
      throw StateError(
        'A saved Chess session exists or is corrupted. Recover or discard it before starting another session.',
      );
    }

    final storedReceipt = _preferences.chessCompletionReceipt;
    if (storedReceipt != null && storedReceipt.trim().isNotEmpty) {
      if (ChessCompletionReceipt.tryParse(storedReceipt) == null) {
        throw StateError(
          'The saved Chess completion receipt is corrupted. It must be recovered or repaired before starting another session.',
        );
      }
      throw StateError('A previous chess session is still finishing.');
    }

    final expectedUrl = mode == 'play'
        ? EconomyConfig.chessPlayUrl
        : EconomyConfig.lichessStudyUrl;
    if (url != expectedUrl) {
      throw ArgumentError.value(
        url,
        'url',
        'does not match the selected Chess mode',
      );
    }
    _isBusy = true;
    notifyListeners();
    try {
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
        await _syncNotifications([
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
      return session;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Pauses chess time without discarding the session or its earned-time ledger.
  /// The expected ID makes a delayed notification action harmless after replacement.
  Future<bool> pauseChessSessionIfRunning({
    required String expectedSessionId,
  }) async {
    final session = _activeChessSession;
    if (isBusy ||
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
        await _syncNotifications([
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
    if (isBusy ||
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
        final operations = <Future<bool>>[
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
        await _syncNotifications(operations);
      }
      return true;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Finishes the active chess session using a durable [ChessCompletionReceipt].
  /// If interrupted between reward application, accumulator persistence, and
  /// clearing the active session, calling this again resumes from the frozen
  /// receipt without double-counting elapsed seconds or rewards.
  Future<FocusRecoveryOutcome> finishChessSession({
    String? expectedSessionId,
  }) async {
    if (isBusy) throw StateError('A Focus operation is already running.');
    final rawReceipt = _preferences.chessCompletionReceipt;
    final pendingReceipt = ChessCompletionReceipt.tryParse(rawReceipt);
    if (rawReceipt != null &&
        rawReceipt.trim().isNotEmpty &&
        pendingReceipt == null) {
      throw StateError(
        'The saved Chess completion receipt is corrupted; refusing to recalculate or overwrite its result.',
      );
    }
    final session = _activeChessSession;

    if (pendingReceipt == null &&
        (session == null ||
            (expectedSessionId != null && session.id != expectedSessionId))) {
      throw StateError('The chess session is no longer active.');
    }
    if (pendingReceipt != null &&
        expectedSessionId != null &&
        pendingReceipt.sessionId != expectedSessionId) {
      throw StateError('Another chess session completion is in progress.');
    }

    _isBusy = true;
    notifyListeners();
    try {
      var receipt = pendingReceipt;
      if (receipt == null) {
        final active = session!;
        final elapsedSeconds = active.elapsedSeconds(_clock.stamp());
        final calc = FocusRules.accumulateTimeReward(
          currentSeconds: _preferences.chessAccumulatedSeconds,
          addedSeconds: elapsedSeconds,
          thresholdSeconds: EconomyConfig.chessThresholdSeconds,
          gainPerThreshold: EconomyConfig.chessAttentionGain,
        );
        receipt = ChessCompletionReceipt(
          sessionId: active.id,
          displayLabel: active.displayLabel,
          elapsedSeconds: elapsedSeconds,
          rewardsEarned: calc.rewardsEarned,
          attentionGain: calc.attentionGain,
          remainingSeconds: calc.remainingSeconds,
          attentionBefore: attention,
          rewardApplied: calc.rewardsEarned == 0,
        );
        await _preferences.setChessCompletionReceipt(
          jsonEncode(receipt.toJson()),
        );
      }

      AttentionApplyResult? result;
      if (receipt.rewardsEarned > 0 && !receipt.rewardApplied) {
        result = await _attentionService.apply(
          event: AttentionEventEnum.recover,
          delta: receipt.attentionGain,
          detail: receipt.displayLabel,
          operationKey: 'recover:chess:${receipt.sessionId}',
          durationSeconds: receipt.elapsedSeconds,
          score: 100,
        );
        receipt = receipt.copyWith(
          rewardApplied: true,
          attentionAfter: result.after,
        );
        await _preferences.setChessCompletionReceipt(
          jsonEncode(receipt.toJson()),
        );
      }

      if (!receipt.accumulatorSaved) {
        await _preferences.setChessAccumulatedSeconds(receipt.remainingSeconds);
        receipt = receipt.copyWith(accumulatorSaved: true);
        await _preferences.setChessCompletionReceipt(
          jsonEncode(receipt.toJson()),
        );
      }

      if (!receipt.sessionCleared) {
        final storedActive = ActiveChessSession.tryParse(
          _preferences.activeChessSession,
        );
        if (storedActive != null && storedActive.id != receipt.sessionId) {
          throw StateError(
            'A different Chess session is active; refusing to clear it while recovering ${receipt.sessionId}.',
          );
        }
        await _preferences.clearActiveChessSession();
        _activeChessSession = null;
        receipt = receipt.copyWith(sessionCleared: true);
        await _preferences.setChessCompletionReceipt(
          jsonEncode(receipt.toJson()),
        );
      } else {
        _activeChessSession = null;
      }

      final notifications = _sessionNotifications;
      var notificationsSynced = true;
      if (notifications != null) {
        notificationsSynced = await _syncNotifications([
          notifications.cancelChessCheckIn(sessionId: receipt.sessionId),
          notifications.cancelChessCap(sessionId: receipt.sessionId),
          notifications.cancelChessLiveTimer(sessionId: receipt.sessionId),
        ]);
      }

      // Keep the durable receipt until native cleanup is confirmed. A later
      // reconciliation can retry these idempotent cancellations without
      // applying the reward or accumulator a second time.
      if (notificationsSynced) {
        await _preferences.clearChessCompletionReceipt();
      }

      return FocusRecoveryOutcome(
        score: 100,
        addedSeconds: receipt.elapsedSeconds,
        accumulatedSeconds: receipt.remainingSeconds,
        thresholdSeconds: EconomyConfig.chessThresholdSeconds,
        rewardsEarned: receipt.rewardsEarned,
        attentionBefore: result?.before ?? receipt.attentionBefore,
        attentionAfter:
            result?.after ?? receipt.attentionAfter ?? receipt.attentionBefore,
        result: result,
      );
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Resumes any interrupted chess completion persisted in storage.
  Future<FocusRecoveryOutcome?> recoverPendingChessCompletion() async {
    final rawReceipt = _preferences.chessCompletionReceipt;
    if (rawReceipt == null || rawReceipt.trim().isEmpty) return null;
    final pending = ChessCompletionReceipt.tryParse(rawReceipt);
    if (pending == null) {
      throw StateError(
        'The saved Chess completion receipt is corrupted; automatic recovery was stopped to protect the reward ledger.',
      );
    }
    return finishChessSession(expectedSessionId: pending.sessionId);
  }

  Future<bool> discardChessSession({String? expectedSessionId}) async {
    if (isBusy) return false;
    final rawReceipt = _preferences.chessCompletionReceipt;
    if (rawReceipt != null && rawReceipt.trim().isNotEmpty) {
      // Once a completion receipt exists, Finish has become a durable commit
      // operation. Discard must not erase or bypass that transaction.
      return false;
    }
    final session = _activeChessSession;
    if (expectedSessionId != null &&
        (session == null || session.id != expectedSessionId)) {
      return false;
    }
    _isBusy = true;
    notifyListeners();
    try {
      await _preferences.clearActiveChessSession();
      _activeChessSession = null;
      final notifications = _sessionNotifications;
      if (notifications != null && session != null) {
        await _syncNotifications([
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

  /// Rule 1: 5 minutes playing Schulte table or Stroop effect = +10% focus.
  Future<FocusRecoveryOutcome> finishSchulte({
    required int elapsedSeconds,
    String? operationKey,
  }) async {
    final score = FocusRules.schulteScore(elapsedSeconds: elapsedSeconds);
    return _serializeBrainGameCompletion(
      () => _applyTimeBasedBrainGameRecovery(
        score: score,
        elapsedSeconds: elapsedSeconds,
        detail: 'Schulte table',
        operationKey: operationKey ?? 'recover:schulte:${_idGenerator.next()}',
      ),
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
    return _serializeBrainGameCompletion(
      () => _applyTimeBasedBrainGameRecovery(
        score: score,
        elapsedSeconds: elapsedSeconds,
        detail: 'Stroop effect',
        operationKey: operationKey ?? 'recover:stroop:${_idGenerator.next()}',
      ),
    );
  }

  Future<FocusRecoveryOutcome?> recoverPendingBrainGameCompletion() async {
    final rawReceipt = _preferences.brainGameCompletionReceipt;
    if (rawReceipt == null || rawReceipt.trim().isEmpty) return null;
    final receipt = BrainGameCompletionReceipt.tryParse(rawReceipt);
    if (receipt == null) {
      throw StateError(
        'The saved brain-game completion receipt is corrupted; automatic recovery was stopped to protect the reward ledger.',
      );
    }
    if (receipt.isComplete) return _outcomeFromBrainGameReceipt(receipt);
    return _serializeBrainGameCompletion(
      () => _applyTimeBasedBrainGameRecovery(
        score: receipt.score,
        elapsedSeconds: receipt.elapsedSeconds,
        detail: receipt.detail,
        operationKey: receipt.operationKey,
      ),
    );
  }

  Future<void> _waitForNonBrainFocusOperation() {
    if (!_isBusy) return Future<void>.value();
    if (isDisposed) {
      return Future<void>.error(
        StateError('FocusController was disposed during a pending operation.'),
      );
    }

    final completer = Completer<void>();
    late final VoidCallback listener;
    listener = () {
      if (!_isBusy || isDisposed) {
        removeListener(listener);
        _pendingBrainGameWaiters.remove(completer);
        if (!completer.isCompleted) {
          if (isDisposed) {
            completer.completeError(
              StateError(
                'FocusController was disposed before the pending operation could run.',
              ),
            );
          } else {
            completer.complete();
          }
        }
      }
    };
    _pendingBrainGameWaiters[completer] = listener;
    addListener(listener);
    // Close the race between the initial busy check and listener registration.
    listener();
    return completer.future;
  }

  Future<FocusRecoveryOutcome> _serializeBrainGameCompletion(
    Future<FocusRecoveryOutcome> Function() operation,
  ) {
    final completer = Completer<FocusRecoveryOutcome>();
    _brainGameMutationTail = _brainGameMutationTail.then((_) async {
      if (isDisposed) {
        completer.completeError(StateError('FocusController is disposed.'));
        return;
      }
      _brainGameBusy = true;
      notifyListeners();
      try {
        // A game completion waits for any Spend/Chess mutation that already
        // owns Focus. The shared isBusy guard prevents another one from
        // starting until this durable completion has finished.
        await _waitForNonBrainFocusOperation();
        if (isDisposed) {
          throw StateError('FocusController was disposed before completion.');
        }
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      } finally {
        _brainGameBusy = false;
        notifyListeners();
      }
    });
    return completer.future;
  }

  Future<FocusRecoveryOutcome> _applyTimeBasedBrainGameRecovery({
    required int score,
    required int elapsedSeconds,
    required String detail,
    required String operationKey,
  }) async {
    final rawReceipt = _preferences.brainGameCompletionReceipt;
    final existing = BrainGameCompletionReceipt.tryParse(rawReceipt);
    if (rawReceipt != null &&
        rawReceipt.trim().isNotEmpty &&
        existing == null) {
      throw StateError(
        'The saved brain-game completion receipt is corrupted; refusing to overwrite it.',
      );
    }

    if (existing != null &&
        !existing.isComplete &&
        existing.operationKey != operationKey) {
      throw StateError(
        'A previous brain-game completion is still pending recovery.',
      );
    }

    var receipt = existing;
    if (receipt == null || receipt.operationKey != operationKey) {
      final safeElapsed = elapsedSeconds < 0 ? 0 : elapsedSeconds;
      final calc = FocusRules.accumulateTimeReward(
        currentSeconds: _preferences.brainGameAccumulatedSeconds,
        addedSeconds: safeElapsed,
        thresholdSeconds: EconomyConfig.brainGameThresholdSeconds,
        gainPerThreshold: EconomyConfig.brainGameAttentionGain,
      );
      receipt = BrainGameCompletionReceipt(
        operationKey: operationKey,
        detail: detail,
        score: score,
        elapsedSeconds: safeElapsed,
        rewardsEarned: calc.rewardsEarned,
        attentionGain: calc.attentionGain,
        remainingSeconds: calc.remainingSeconds,
        attentionBefore: attention,
        rewardApplied: calc.rewardsEarned == 0,
      );
      await _preferences.setBrainGameCompletionReceipt(
        jsonEncode(receipt.toJson()),
      );
    } else if (receipt.detail != detail ||
        receipt.score != score ||
        receipt.elapsedSeconds != (elapsedSeconds < 0 ? 0 : elapsedSeconds)) {
      throw StateError(
        'The brain-game operation key is already bound to a different result.',
      );
    }

    AttentionApplyResult? result;
    if (receipt.rewardsEarned > 0 && !receipt.rewardApplied) {
      result = await _attentionService.apply(
        event: AttentionEventEnum.recover,
        delta: receipt.attentionGain,
        detail: receipt.detail,
        operationKey: receipt.operationKey,
        durationSeconds: receipt.elapsedSeconds,
        score: receipt.score,
      );
      receipt = receipt.copyWith(
        rewardApplied: true,
        attentionAfter: result.after,
      );
      await _preferences.setBrainGameCompletionReceipt(
        jsonEncode(receipt.toJson()),
      );
    }

    if (!receipt.accumulatorSaved) {
      // This is an absolute value frozen in the receipt, not an increment.
      // Repeating the write after a crash cannot count the game twice.
      await _preferences.setBrainGameAccumulatedSeconds(
        receipt.remainingSeconds,
      );
      receipt = receipt.copyWith(accumulatorSaved: true);
      await _preferences.setBrainGameCompletionReceipt(
        jsonEncode(receipt.toJson()),
      );
    }

    return _outcomeFromBrainGameReceipt(receipt, result: result);
  }

  FocusRecoveryOutcome _outcomeFromBrainGameReceipt(
    BrainGameCompletionReceipt receipt, {
    AttentionApplyResult? result,
  }) => FocusRecoveryOutcome(
    score: receipt.score,
    addedSeconds: receipt.elapsedSeconds,
    accumulatedSeconds: receipt.remainingSeconds,
    thresholdSeconds: EconomyConfig.brainGameThresholdSeconds,
    rewardsEarned: receipt.rewardsEarned,
    attentionBefore: result?.before ?? receipt.attentionBefore,
    attentionAfter:
        result?.after ?? receipt.attentionAfter ?? receipt.attentionBefore,
    result: result,
  );

  @override
  void dispose() {
    for (final entry in _pendingBrainGameWaiters.entries.toList()) {
      removeListener(entry.value);
      if (!entry.key.isCompleted) {
        entry.key.completeError(
          StateError(
            'FocusController was disposed before the pending operation could run.',
          ),
        );
      }
    }
    _pendingBrainGameWaiters.clear();
    unawaited(_attentionSubscription.cancel());
    unawaited(_progressSubscription.cancel());
    unawaited(_spendSubscription.cancel());
    super.dispose();
  }
}
