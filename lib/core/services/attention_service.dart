import 'dart:async';

import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/data/repositories/attention_repository.dart';
import 'package:life_game/core/data/repositories/progress_repository.dart';
import 'package:life_game/core/domain/attention_rules.dart';
import 'package:life_game/core/domain/focus_rules.dart';
import 'package:life_game/core/enums/attention_event_enum.dart';
import 'package:life_game/core/enums/attention_zone_enum.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/attention_record_model.dart';
import 'package:life_game/core/models/progress_model.dart';

class RecoveryLimitReachedException implements Exception {
  const RecoveryLimitReachedException();

  @override
  String toString() => 'Daily Recover limit reached.';
}

class AttentionApplyResult {
  const AttentionApplyResult({
    required this.before,
    required this.after,
    required this.appliedDelta,
    required this.record,
    required this.isDuplicate,
  });

  final double before;
  final double after;
  final double appliedDelta;
  final AttentionRecordModel record;
  final bool isDuplicate;

  AttentionZoneEnum get beforeZone => AttentionRules.zoneFor(before);
  AttentionZoneEnum get afterZone => AttentionRules.zoneFor(after);
  bool get enteredCritical =>
      beforeZone != AttentionZoneEnum.critical &&
          afterZone == AttentionZoneEnum.critical;
}


class AttentionService {
  AttentionService({
    required this._progressRepository,
    required this._attentionRepository,
    required this._preferences,
    required this._clock,
    required this._idGenerator,
  });

  final ProgressRepository _progressRepository;
  final AttentionRepository _attentionRepository;
  final PreferencesManager _preferences;
  final GuardedClock _clock;
  final IdGenerator _idGenerator;
  Future<void> _mutationTail = Future<void>.value();

  int get recoverGamesToday =>
      _attentionRepository.recoverCountForDay(DayKey.of(_clock.now()));

  /// Recovery games are unlimited per day.
  int get recoverGamesRemaining => 999999;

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

  Future<AttentionApplyResult> apply({
    required AttentionEventEnum event,
    required double delta,
    required String detail,
    required String operationKey,
    int? durationSeconds,
    int? score,
  }) => _serialize(
        () => _apply(
      event: event,
      delta: delta,
      detail: detail,
      operationKey: operationKey,
      durationSeconds: durationSeconds,
      score: score,
    ),
  );

  /// Applies the daily -20% focus decay for every 6:00 AM local-time
  /// checkpoint that has passed since the last recorded decay day.
  ///
  /// On first run (no stored checkpoint), records the current cycle without
  /// deducting attention so new users begin cleanly at their initial focus.
  Future<List<AttentionApplyResult>> applyDailyDecayIfDue() =>
      _serialize(() async {
        final now = _clock.now().toLocal();
        final currentCycleKey = FocusRules.latestDecayCycleKey(now);
        final lastDecayDay = _preferences.lastDailyDecayDay;

        if (lastDecayDay == null) {
          await _preferences.setLastDailyDecayDay(currentCycleKey);
          return const <AttentionApplyResult>[];
        }

        final missedKeys = FocusRules.missedDecayCycleKeys(
          lastDecayDay: lastDecayDay,
          now: now,
        );
        if (missedKeys.isEmpty) {
          return const <AttentionApplyResult>[];
        }

        final results = <AttentionApplyResult>[];
        for (final cycleKey in missedKeys) {
          final result = await _apply(
            event: AttentionEventEnum.dailyDecay,
            delta: -EconomyConfig.dailyAttentionDecayAmount,
            detail: 'Daily 6:00 AM focus decay',
            operationKey: 'decay:6am:$cycleKey',
          );
          results.add(result);
        }

        await _preferences.setLastDailyDecayDay(currentCycleKey);
        return results;
      });

  Future<AttentionApplyResult> _apply({
    required AttentionEventEnum event,
    required double delta,
    required String detail,
    required String operationKey,
    int? durationSeconds,
    int? score,
  }) async {
    final cleanDetail = detail.trim();
    final cleanKey = operationKey.trim();
    if (cleanDetail.isEmpty || cleanKey.isEmpty || !delta.isFinite) {
      throw ArgumentError(
        'Attention event requires detail, key and finite delta.',
      );
    }
    final isNegativeEvent =
        event == AttentionEventEnum.spend ||
        event == AttentionEventEnum.dailyDecay;
    if ((isNegativeEvent && delta > 0) ||
        (!isNegativeEvent && delta < 0)) {
      throw ArgumentError('Attention delta direction does not match event.');
    }
    if (durationSeconds != null && durationSeconds < 0) {
      throw ArgumentError.value(durationSeconds, 'durationSeconds');
    }
    if (score != null && (score < 0 || score > 100)) {
      throw ArgumentError.value(score, 'score');
    }

    final duplicate = _attentionRepository.getByOperationKey(cleanKey);
    if (duplicate != null) {
      final expectedAfter = AttentionRules.clamp(duplicate.before + delta);
      if (duplicate.eventKey != event.name ||
          duplicate.detail != cleanDetail ||
          duplicate.durationSeconds != durationSeconds ||
          duplicate.score != score ||
          expectedAfter != duplicate.after) {
        throw StateError(
          'Attention operation key is already used by a different event.',
        );
      }
      await _restoreLatest();
      return AttentionApplyResult(
        before: duplicate.before,
        after: duplicate.after,
        appliedDelta: duplicate.delta,
        record: duplicate,
        isDuplicate: true,
      );
    }

    await _restoreLatest();

    final stampedAt = _clock.stamp();
    final dayKey = DayKey.of(stampedAt);
    // Daily recovery game limit removed: players can play unlimited games per day.

    final current = _progressRepository.getCurrent() ?? _initialProgress();
    final before = AttentionRules.clamp(current.attention);
    final after = AttentionRules.clamp(before + delta);
    final appliedDelta = after - before;
    final id = _idGenerator.next();
    final record = AttentionRecordModel(
      id: id,
      at: stampedAt.toUtc().millisecondsSinceEpoch,
      dayKey: dayKey,
      eventKey: event.name,
      before: before,
      after: after,
      delta: appliedDelta,
      detail: cleanDetail,
      durationSeconds: durationSeconds,
      score: score,
      operationKey: cleanKey,
    );

    await _attentionRepository.save(record);
    final timestamp = stampedAt.toUtc().millisecondsSinceEpoch;
    await _progressRepository.update(
      fallback: _initialProgress(),
      transform: (latest) => latest.copyWith(
        attention: after,
        lastKnownAt: latest.lastKnownAt > timestamp
            ? latest.lastKnownAt
            : timestamp,
      ),
    );

    return AttentionApplyResult(
      before: before,
      after: after,
      appliedDelta: appliedDelta,
      record: record,
      isDuplicate: false,
    );
  }


  Future<void> restoreFromLog() => _serialize(_restoreLatest);

  Future<void> _restoreLatest() async {
    final latest = _attentionRepository.getLatest();
    if (latest == null) return;
    final restoredAttention = AttentionRules.clamp(latest.after);
    final current = _progressRepository.getCurrent();
    if (current == null ||
        current.attention != restoredAttention ||
        current.lastKnownAt < latest.at) {
      await _progressRepository.update(
        fallback: _initialProgress(),
        transform: (current) => current.copyWith(
          attention: restoredAttention,
          lastKnownAt: current.lastKnownAt > latest.at
              ? current.lastKnownAt
              : latest.at,
        ),
      );
    }
    _clock.restore(DateTime.fromMillisecondsSinceEpoch(latest.at, isUtc: true));
  }

  ProgressModel _initialProgress() => ProgressModel(
    totalCharacterXp: 0,
    attention: EconomyConfig.initialAttention,
    lastKnownAt: _clock.now().toUtc().millisecondsSinceEpoch,
  );
}