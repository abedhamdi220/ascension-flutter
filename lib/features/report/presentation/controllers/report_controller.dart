import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/data/repositories/attention_repository.dart';
import 'package:life_game/core/data/repositories/goal_repository.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/data/repositories/project_txn_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/domain/daily_report_rules.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/mixins/safe_notify_mixin.dart';
import 'package:life_game/core/models/daily_report_data.dart';

/// Builds daily summaries on demand from the XP, attention, business and goal
/// ledgers. Only the once-per-day presentation marker is persisted.
class ReportController extends ChangeNotifier with SafeNotifyMixin {
  ReportController({
    required this._pointsRepository,
    required this._attentionRepository,
    required this._projectTxnRepository,
    required this._goalRepository,
    required this._skillRepository,
    required this._preferences,
    required this._clock,
  }) {
    _subscriptions = [
      _pointsRepository.watchChanges().listen((_) => _notifyChanged()),
      _attentionRepository.watchChanges().listen((_) => _notifyChanged()),
      _projectTxnRepository.watchChanges().listen((_) => _notifyChanged()),
      _goalRepository.watchChanges().listen((_) => _notifyChanged()),
      _skillRepository.watchChanges().listen((_) => _notifyChanged()),
    ];
  }

  final PointsRepository _pointsRepository;
  final AttentionRepository _attentionRepository;
  final ProjectTxnRepository _projectTxnRepository;
  final GoalRepository _goalRepository;
  final SkillRepository _skillRepository;
  final PreferencesManager _preferences;
  final GuardedClock _clock;
  late final List<StreamSubscription<void>> _subscriptions;
  Future<String?>? _dayCheck;
  String? _lastReportCheckedInMemory;
  final Map<String, DailyReportData> _reportCache = {};

  String get todayDayKey => DayKey.of(_clock.now());

  DailyReportData reportForDay(String dayKey) =>
      _reportCache.putIfAbsent(dayKey, () {
        final skillKinds = <String, SkillKindEnum>{
          for (final skill in _skillRepository.getAll()) skill.id: skill.kind,
        };
        return DailyReportRules.calculate(
          dayKey: dayKey,
          points: _pointsRepository.entries,
          attentionRecords: _attentionRepository.getAll(),
          businessTransactions: _projectTxnRepository.getAll(),
          goals: _goalRepository.getAll(),
          skillKindsById: skillKinds,
        );
      });

  List<String> get availableDayKeys => DailyReportRules.availableDayKeys(
    points: _pointsRepository.entries,
    todayDayKey: todayDayKey,
  );

  /// Prepares yesterday's report without consuming the once-per-day marker.
  /// The caller commits the marker only after the Navigator accepts the route;
  /// if navigation is not ready, a later resume can safely retry.
  Future<String?> prepareYesterdayReport() {
    final pending = _dayCheck;
    if (pending != null) return pending;
    final future = _prepareYesterdayReport();
    _dayCheck = future;
    return future.whenComplete(() {
      if (identical(_dayCheck, future)) _dayCheck = null;
    });
  }

  Future<String?> _prepareYesterdayReport() async {
    while (true) {
      final today = todayDayKey;
      final previousCheck = _effectiveLastReportDay;
      if (previousCheck != null && previousCheck.compareTo(today) >= 0) {
        if (todayDayKey != today) continue;
        return null;
      }

      final yesterday = DailyReportRules.yesterdayToPresent(
        points: _pointsRepository.entries,
        todayDayKey: today,
        lastCheckedDayKey: previousCheck,
      );
      if (yesterday == null) {
        // Days without XP-ledger entries are checked once without showing a
        // report. Keep this marker in memory if preferences temporarily fails,
        // avoiding repeated resume callbacks in the same process.
        await _persistLastReportDay(today);
        if (todayDayKey != today) continue;
        return null;
      }

      // A local-midnight rollover during preparation must be recalculated for
      // the new day, not present a stale report from two days ago.
      if (todayDayKey != today) continue;

      // Do not advance the marker yet. If navigation fails, the report remains
      // eligible for the next attempt.
      return yesterday;
    }
  }

  String? get _effectiveLastReportDay {
    final persisted = _preferences.lastReportDay;
    final memory = _lastReportCheckedInMemory;
    if (persisted == null) return memory;
    if (memory == null || persisted.compareTo(memory) >= 0) return persisted;
    return memory;
  }

  Future<void> markYesterdayReportPresented(String reportDayKey) async {
    DayKey.parse(reportDayKey);

    // The checked-through day is the day after the prepared report day. Do not
    // revalidate against today's clock here: midnight may pass while the route
    // is opening, and the report was valid when it was prepared.
    await _persistLastReportDay(DayKey.shift(reportDayKey, 1));
  }

  Future<void> _persistLastReportDay(String candidate) async {
    final current = _effectiveLastReportDay;
    final value = current != null && current.compareTo(candidate) > 0
        ? current
        : candidate;
    _lastReportCheckedInMemory = value;
    await _preferences.setLastReportDay(value);
  }

  void _notifyChanged() {
    if (isDisposed) return;
    _reportCache.clear();
    notifyListeners();
  }

  Future<void> refresh() async {
    _notifyChanged();
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }
}
