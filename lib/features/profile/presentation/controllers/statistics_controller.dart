import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/data/repositories/goal_repository.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/data/repositories/project_txn_repository.dart';
import 'package:life_game/core/data/repositories/session_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/domain/stats_rules.dart';
import 'package:life_game/core/enums/request_status_enum.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/enums/stats_period_enum.dart';
import 'package:life_game/core/mixins/safe_notify_mixin.dart';
import 'package:life_game/core/models/statistics_data.dart';

class StatisticsController extends ChangeNotifier with SafeNotifyMixin {
  StatisticsController({
    required this._sessionRepository,
    required this._pointsRepository,
    required this._projectTxnRepository,
    required this._goalRepository,
    required this._skillRepository,
    required this._clock,
  }) {
    _subscriptions = [
      _sessionRepository.watchChanges().listen((_) => _reload()),
      _pointsRepository.watchChanges().listen((_) => _reload()),
      _projectTxnRepository.watchChanges().listen((_) => _reload()),
      _goalRepository.watchChanges().listen((_) => _reload()),
      _skillRepository.watchChanges().listen((_) => _reload()),
    ];
    _reload();
    _scheduleDayBoundaryRefresh();
  }

  final SessionRepository _sessionRepository;
  final PointsRepository _pointsRepository;
  final ProjectTxnRepository _projectTxnRepository;
  final GoalRepository _goalRepository;
  final SkillRepository _skillRepository;
  final GuardedClock _clock;

  late final List<StreamSubscription<void>> _subscriptions;
  StatsPeriodEnum _period = StatsPeriodEnum.week;
  StatisticsData? _data;
  Object? _error;
  RequestStatusEnum _status = RequestStatusEnum.initial;
  Timer? _dayBoundaryTimer;

  StatsPeriodEnum get period => _period;
  StatisticsData? get data => _data;
  Object? get error => _error;
  RequestStatusEnum get status => _status;
  bool get hasData => _data != null && _status == RequestStatusEnum.success;

  void selectPeriod(StatsPeriodEnum period) {
    if (isDisposed || _period == period) return;
    _period = period;
    _reload();
  }

  Future<void> refresh() async {
    if (isDisposed) return;
    _scheduleDayBoundaryRefresh();
    _reload();
  }

  void _scheduleDayBoundaryRefresh() {
    if (isDisposed) return;
    _dayBoundaryTimer?.cancel();
    final now = _clock.now().toLocal();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    final delay =
        nextMidnight.difference(now) + const Duration(milliseconds: 100);
    _dayBoundaryTimer = Timer(delay.isNegative ? Duration.zero : delay, () {
      _dayBoundaryTimer = null;
      if (isDisposed) return;
      _reload();
      _scheduleDayBoundaryRefresh();
    });
  }

  void _reload() {
    if (isDisposed) return;
    try {
      final kinds = <String, SkillKindEnum>{};
      for (final skill in _skillRepository.getAll()) {
        final kind = skill.kindOrNull;
        if (kind != null) kinds[skill.id] = kind;
      }
      _data = StatsRules.calculate(
        period: _period,
        todayDayKey: DayKey.of(_clock.now()),
        sessions: _sessionRepository.getAll(),
        points: _pointsRepository.entries,
        transactions: _projectTxnRepository.getAll(),
        goals: _goalRepository.getAll(),
        skillKindsById: kinds,
      );
      _error = null;
      _status = RequestStatusEnum.success;
    } catch (error) {
      _error = error;
      _data = null;
      _status = RequestStatusEnum.failure;
    }
    if (!isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _dayBoundaryTimer?.cancel();
    _dayBoundaryTimer = null;
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }
}
