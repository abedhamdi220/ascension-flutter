import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/data/repositories/achievement_repository.dart';
import 'package:life_game/core/data/repositories/goal_repository.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/data/repositories/project_repository.dart';
import 'package:life_game/core/data/repositories/session_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/data/repositories/task_repository.dart';
import 'package:life_game/core/domain/achievement_catalog.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/domain/skill_curve.dart';
import 'package:life_game/core/domain/streak_rules.dart';
import 'package:life_game/core/mixins/safe_notify_mixin.dart';
import 'package:life_game/core/models/session_model.dart';

class AchievementController extends ChangeNotifier
    with SafeNotifyMixin, WidgetsBindingObserver {
  AchievementController({
    required this._achievementRepository,
    required this._pointsRepository,
    required this._sessionRepository,
    required this._skillRepository,
    required this._taskRepository,
    required this._projectRepository,
    required this._goalRepository,
    required this._clock,
  }) {
    WidgetsBinding.instance.addObserver(this);
    _subscriptions = [
      _pointsRepository.watchChanges().listen((_) => _scheduleReconcile()),
      _sessionRepository.watchChanges().listen((_) => _scheduleReconcile()),
      _skillRepository.watchChanges().listen((_) => _scheduleReconcile()),
      _taskRepository.watchChanges().listen((_) => _scheduleReconcile()),
      _projectRepository.watchChanges().listen((_) => _scheduleReconcile()),
      _goalRepository.watchChanges().listen((_) => _scheduleReconcile()),
      _achievementRepository.watchChanges().listen((_) => _reload()),
    ];
    _ready = _reconcileAndReload();
    _mutationTail = _ready;
    _scheduleDayBoundaryRefresh();
  }

  final AchievementRepository _achievementRepository;
  final PointsRepository _pointsRepository;
  final SessionRepository _sessionRepository;
  final SkillRepository _skillRepository;
  final TaskRepository _taskRepository;
  final ProjectRepository _projectRepository;
  final GoalRepository _goalRepository;
  final GuardedClock _clock;

  late final List<StreamSubscription<void>> _subscriptions;
  late final Future<void> _ready;
  Future<void> _mutationTail = Future<void>.value();
  List<String> _unlockedKeys = const [];
  Map<String, int> _unlockedAtByKey = const {};
  StreakSummary _streak = const StreakSummary(current: 0, best: 0);
  Object? _error;
  Timer? _dayBoundaryTimer;

  Future<void> get ready => _ready;
  Object? get error => _error;
  StreakSummary get streak => _streak;
  int get unlockedCount => _unlockedKeys.length;
  int get totalCount => AchievementCatalog.count;
  int? get nextStreakMilestone {
    for (final milestone in EconomyConfig.streakMilestones) {
      if (_streak.current < milestone) return milestone;
    }
    return null;
  }

  double get streakMilestoneProgress {
    final milestones = EconomyConfig.streakMilestones;
    var previous = 0;
    for (final milestone in milestones) {
      if (_streak.current < milestone) {
        return ((_streak.current - previous) / (milestone - previous))
            .clamp(0.0, 1.0)
            .toDouble();
      }
      previous = milestone;
    }
    return 1;
  }

  List<String> get unlockedKeys => _unlockedKeys;
  bool isUnlocked(String key) => _unlockedKeys.contains(key);
  int? unlockedAtFor(String key) => _unlockedAtByKey[key];
  List<AchievementDefinition> get definitions => AchievementCatalog.all;

  void _scheduleReconcile() {
    if (isDisposed) return;
    unawaited(_enqueueReconcile());
  }

  Future<void> _enqueueReconcile() {
    if (isDisposed) return Future<void>.value();
    final next = _mutationTail.then((_) => _reconcileAndReload()).catchError((
      Object error,
    ) {
      _error = error;
      if (!isDisposed) notifyListeners();
    });
    _mutationTail = next;
    return next;
  }

  Future<void> refresh() {
    if (isDisposed) return Future<void>.value();
    _scheduleDayBoundaryRefresh();
    return _enqueueReconcile();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !isDisposed) {
      // Timers may be delayed while the OS suspends the process. Recompute the
      // local-day streak and re-arm the next midnight boundary on resume.
      unawaited(refresh());
    }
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
      unawaited(_enqueueReconcile());
      _scheduleDayBoundaryRefresh();
    });
  }

  Future<void> _reconcileAndReload() async {
    if (isDisposed) return;
    try {
      final tasks = _taskRepository.getAll();
      final sessions = _sessionRepository
          .getAll()
          .where(_isValidSession)
          .toList(growable: false);
      final goals = _goalRepository.getAll();
      final activeDays = _pointsRepository.activeDayKeys;
      _streak = StreakRules.calculate(
        activeDayKeys: activeDays,
        todayDayKey: DayKey.of(_clock.now()),
      );

      final firstStep =
          tasks.any((task) => task.done && !task.cancelled) ||
          sessions.isNotEmpty;
      final focusMaster =
          sessions.fold<int>(
            0,
            (total, session) =>
                total + (session.activeSeconds > 0 ? session.activeSeconds : 0),
          ) >=
          EconomyConfig.achievementFocusMasterSeconds;
      // Inspect the ledger IDs, not only currently existing skill rows.
      // A deleted skill may still have earned Level 10 historically.
      final skillXpById = <String, int>{};
      for (final entry in _pointsRepository.entries) {
        final skillId = entry.skillId;
        if (skillId == null) continue;
        skillXpById.update(
          skillId,
          (value) => value + entry.skillXp,
          ifAbsent: () => entry.skillXp,
        );
      }
      final skillBuilder = skillXpById.values.any(
        (xp) => SkillCurve.levelFor(xp) >= 10,
      );
      final entrepreneur = _projectRepository.getAll().isNotEmpty;
      final consistency =
          _streak.best >= EconomyConfig.achievementConsistencyDays;
      final goalMaster = goals.any((goal) => goal.isCompleted);

      final criteria = <String, bool>{
        'first_step': firstStep,
        'focus_master': focusMaster,
        'skill_builder': skillBuilder,
        'entrepreneur': entrepreneur,
        'consistency': consistency,
        'goal_master': goalMaster,
      };
      for (final definition in AchievementCatalog.all) {
        if (isDisposed) return;
        if (criteria[definition.key] != true) continue;
        await _achievementRepository.unlockIfAbsent(
          key: definition.key,
          unlockedAt: _clock.stamp().toUtc().millisecondsSinceEpoch,
        );
      }
      if (isDisposed) return;
      _error = null;
      _reload(preserveError: true);
    } catch (error) {
      if (isDisposed) return;
      _error = error;
      _reload(preserveError: true);
    }
  }

  static bool _isValidSession(SessionModel session) {
    if (session.startedAt <= 0 ||
        session.endedAt < session.startedAt ||
        session.activeSeconds < 0) {
      return false;
    }
    try {
      DayKey.parse(session.dayKey);
    } on FormatException {
      return false;
    }
    return true;
  }

  void _reload({bool preserveError = false}) {
    if (isDisposed) return;
    try {
      final records = _achievementRepository.getAll();
      _unlockedKeys = List.unmodifiable(records.map((item) => item.key));
      _unlockedAtByKey = Map.unmodifiable({
        for (final record in records) record.key: record.unlockedAt,
      });
      if (!preserveError) _error = null;
    } catch (error) {
      // A damaged or temporarily unavailable Hive box must not escape from a
      // stream callback and take down the Profile route. Keep the last known
      // snapshot so a transient failure does not visually relock achievements.
      _error = error;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dayBoundaryTimer?.cancel();
    _dayBoundaryTimer = null;
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }
}
