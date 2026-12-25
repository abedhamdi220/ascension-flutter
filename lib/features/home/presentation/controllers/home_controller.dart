import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/domain/attention_rules.dart';
import 'package:life_game/core/domain/character_curve.dart';
import 'package:life_game/core/domain/daily_report_rules.dart';
import 'package:life_game/core/domain/day_tier_rules.dart';
import 'package:life_game/core/domain/streak_rules.dart';
import 'package:life_game/core/domain/skill_curve.dart';
import 'package:life_game/core/domain/characteristic_rules.dart';
import 'package:life_game/core/enums/attention_zone_enum.dart';
import 'package:life_game/core/enums/chess_piece_enum.dart';
import 'package:life_game/core/enums/day_tier_enum.dart';
import 'package:life_game/core/mixins/safe_notify_mixin.dart';
import 'package:life_game/core/models/progress_model.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/data/repositories/progress_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/data/repositories/profession_repository.dart';
import 'package:life_game/core/data/repositories/characteristic_repository.dart';
import 'package:life_game/core/data/repositories/goal_repository.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/data/repositories/daily_rank_snapshot_repository.dart';
import 'package:life_game/core/data/repositories/project_txn_repository.dart';
import 'package:life_game/core/data/repositories/task_repository.dart';
import 'package:life_game/core/models/daily_rank_snapshot_model.dart';
import 'package:life_game/core/domain/plan_rules.dart';

import 'package:life_game/core/enums/skill_kind_enum.dart';

/// Aggregates Home data from Profile, Progress, and the ledger without placeholder values.
class HomeController extends ChangeNotifier with SafeNotifyMixin {
  HomeController({
    required this._progressRepository,
    required this._pointsRepository,
    required this._skillRepository,
    required this._professionRepository,
    required this._characteristicRepository,
    required this._goalRepository,
    required this._taskRepository,
    this._projectTxnRepository,
    this._preferences,
    this._dailyRankSnapshotRepository,
    required this._clock,
  }) : _progress = null,
       _ledgerCharacterXp = 0 {
    _refreshProgressSnapshot();
    _refreshDaily();
    _scheduleDayBoundaryRefresh();
    _refreshFoundation();
    _refreshProfession();
    _refreshPlan();
    _goalSubscription = _goalRepository.watchChanges().listen((_) {
      if (isDisposed) return;
      _refreshPlan();
      notifyListeners();
    });
    _taskPlanSubscription = _taskRepository.watchChanges().listen((_) {
      if (isDisposed) return;
      _refreshPlan();
      notifyListeners();
    });
    _professionSubscription = _professionRepository.watchChanges().listen((_) {
      if (isDisposed) return;
      _refreshProfession();
      notifyListeners();
    });
    _characteristicSubscription = _characteristicRepository
        .watchChanges()
        .listen((_) {
          if (isDisposed) return;
          _refreshProfession();
          notifyListeners();
        });
    _progressSubscription = _progressRepository.watchCurrent().listen((value) {
      if (isDisposed) return;
      _progress = value;
      _refreshDaily();
      notifyListeners();
    });
    _skillSubscription = _skillRepository.watchChanges().listen((_) {
      if (isDisposed) return;
      _refreshDaily();
      _refreshFoundation();
      _refreshProfession();
      notifyListeners();
    });
    _projectTxnSubscription = _projectTxnRepository?.watchChanges().listen((_) {
      if (isDisposed) return;
      _refreshDaily();
      notifyListeners();
    });
    _preferences?.dailyTierRequirementsListenable.addListener(
      _handleTierRequirementsChanged,
    );
    _ledgerSubscription = _pointsRepository.watchChanges().listen((_) {
      if (isDisposed) return;
      // The ledger is the source of truth; do not rely on a successful ProgressModel update
      // afterward, so Home is not stale if the app stops between the two writes.
      try {
        _ledgerCharacterXp = _pointsRepository.totalCharacterXp;
        _reportedCalculationErrors.remove('character');
      } catch (error, stackTrace) {
        _reportCalculationError('character', error, stackTrace);
      }
      _refreshDaily();
      _refreshFoundation();
      _refreshProfession();
      notifyListeners();
    });
  }

  final ProgressRepository _progressRepository;
  final PointsRepository _pointsRepository;
  final SkillRepository _skillRepository;
  final ProfessionRepository _professionRepository;
  final CharacteristicRepository _characteristicRepository;
  final GoalRepository _goalRepository;
  final TaskRepository _taskRepository;
  final ProjectTxnRepository? _projectTxnRepository;
  final PreferencesManager? _preferences;
  final DailyRankSnapshotRepository? _dailyRankSnapshotRepository;
  final GuardedClock _clock;

  ProgressModel? _progress;
  int _ledgerCharacterXp;
  late final StreamSubscription<ProgressModel?> _progressSubscription;
  late final StreamSubscription<void> _ledgerSubscription;
  late final StreamSubscription<void> _skillSubscription;
  late final StreamSubscription<void> _professionSubscription;
  late final StreamSubscription<void> _characteristicSubscription;
  late final StreamSubscription<void> _goalSubscription;
  late final StreamSubscription<void> _taskPlanSubscription;
  StreamSubscription<void>? _projectTxnSubscription;
  int _foundationLevel = 1;
  double _foundationProgress = 0;
  int _professionLevel = 1;
  double _professionProgress = 0;
  int _planLevel = 1;
  double _planProgress = 0;
  int _dailyCharacterXp = 0;
  Timer? _dayBoundaryTimer;
  DayTierProgress _dailyProgress = const DayTierProgress(
    tier: DayTierEnum.blackIron,
    nextTier: DayTierEnum.bronze,
    remaining: 6,
  );
  StreakSummary _streak = const StreakSummary(current: 0, best: 0);
  final Set<String> _reportedCalculationErrors = {};

  int get totalCharacterXp => _ledgerCharacterXp;
  int get level => CharacterCurve.levelFor(totalCharacterXp);
  int get pointsInLevel => CharacterCurve.pointsInLevel(totalCharacterXp);
  double get levelProgress => CharacterCurve.levelProgress(totalCharacterXp);
  ChessPieceEnum get piece => CharacterCurve.pieceFor(level);
  double get pieceBandFill => CharacterCurve.bandFill(totalCharacterXp);
  String get titleKey => CharacterCurve.titleKeyForLevel(level);

  double get attention =>
      _progress?.attention ?? EconomyConfig.initialAttention;
  int get displayedAttention => AttentionRules.displayValue(attention);
  AttentionZoneEnum get attentionZone => AttentionRules.zoneFor(attention);

  int get dailyCharacterXp => _dailyCharacterXp;
  DayTierEnum get dailyTier => _dailyProgress.tier;
  DayTierProgress get dailyProgress => _dailyProgress;
  int? get remainingToNextTier => _dailyProgress.remaining;
  DayTierEnum? get nextTier => _dailyProgress.nextTier;
  int get currentStreak => _streak.current;
  int get bestStreak => _streak.best;
  int get foundationLevel => _foundationLevel;
  double get foundationProgress => _foundationProgress;
  int get professionLevel => _professionLevel;
  double get professionProgress => _professionProgress;
  int get planLevel => _planLevel;
  double get planProgress => _planProgress;

  /// Called when the app resumes from the background to calculate the new local day.
  void refresh() {
    if (isDisposed) return;
    _refreshProgressSnapshot();
    _refreshDaily();
    _refreshFoundation();
    _refreshProfession();
    _refreshPlan();
    _scheduleDayBoundaryRefresh();
    notifyListeners();
  }

  /// Refreshes day-scoped dashboard values even when the app remains in the
  /// foreground across local midnight and no repository emits a new event.
  /// App resume also re-arms this timer, covering time-zone/date changes while
  /// the application was backgrounded.
  void _scheduleDayBoundaryRefresh() {
    if (isDisposed) return;
    _dayBoundaryTimer?.cancel();

    final now = _clock.now().toLocal();
    final nextLocalMidnight = DateTime(now.year, now.month, now.day + 1);
    final untilBoundary = nextLocalMidnight.difference(now);
    final delay =
        (untilBoundary.isNegative ? Duration.zero : untilBoundary) +
        const Duration(milliseconds: 100);

    _dayBoundaryTimer = Timer(delay, () {
      _dayBoundaryTimer = null;
      if (isDisposed) return;

      _refreshDaily();
      notifyListeners();
      _scheduleDayBoundaryRefresh();
    });
  }

  void _refreshProgressSnapshot() {
    if (isDisposed) return;
    try {
      _progress = _progressRepository.getCurrent();
      _reportedCalculationErrors.remove('progress');
    } catch (error, stackTrace) {
      // Keep the last known progress snapshot if a transient read fails.
      _reportCalculationError('progress', error, stackTrace);
    }

    try {
      _ledgerCharacterXp = _pointsRepository.totalCharacterXp;
      _reportedCalculationErrors.remove('character');
    } catch (error, stackTrace) {
      // Keep the last known XP snapshot if a transient ledger read fails.
      _reportCalculationError('character', error, stackTrace);
    }
  }

  void _refreshFoundation() {
    if (isDisposed) return;
    try {
      final roots = _skillRepository.getFoundationRoots();
      if (roots.isEmpty) {
        _foundationLevel = 1;
        _foundationProgress = 0;
        _reportedCalculationErrors.remove('foundation');
        return;
      }

      var totalLevels = 0;
      var totalProgress = 0.0;
      for (final skill in roots) {
        final skillXp = _pointsRepository.sumSkillXpForSkill(skill.id);
        totalLevels += SkillCurve.levelFor(skillXp);
        totalProgress += SkillCurve.progressFor(skillXp);
      }
      _foundationLevel = (totalLevels / roots.length).floor();
      _foundationProgress = totalProgress / roots.length;
      _reportedCalculationErrors.remove('foundation');
    } catch (error, stackTrace) {
      // Keep the last known ring values; do not display a false reset to Lv 1.
      _reportCalculationError('foundation', error, stackTrace);
    }
  }

  void _refreshProfession() {
    if (isDisposed) return;
    try {
      final current = _professionRepository.getCurrent();
      if (current == null) {
        _professionLevel = 1;
        _professionProgress = 0;
        _reportedCalculationErrors.remove('profession');
        return;
      }
      final groups = _characteristicRepository
          .getByProfession(current.id)
          .map(
            (characteristic) => _skillRepository
                .getByCharacteristic(characteristic.id)
                .where(
                  (skill) =>
                      skill.kind == SkillKindEnum.profession &&
                      skill.parentSkillId == null,
                ),
          );
      final professionLevel = CharacteristicRules.levelForGroups(
        groups,
        _pointsRepository.sumSkillXpForSkill,
      );
      final professionProgress = CharacteristicRules.progressForGroups(
        groups,
        _pointsRepository.sumSkillXpForSkill,
      );
      _professionLevel = professionLevel;
      _professionProgress = professionProgress;
      _reportedCalculationErrors.remove('profession');
    } catch (error, stackTrace) {
      // Preserve the last successfully calculated profession overview.
      _reportCalculationError('profession', error, stackTrace);
    }
  }

  void _refreshPlan() {
    if (isDisposed) return;
    try {
      final overview = PlanRules.overview(
        goals: _goalRepository.getAll(),
        tasks: _taskRepository.getAll(),
      );
      _planLevel = overview.level;
      _planProgress = overview.progress;
      _reportedCalculationErrors.remove('plan');
    } catch (error, stackTrace) {
      // Keep the last successful Plan overview while its screen presents the
      // explicit failure/retry state for the underlying feature.
      _reportCalculationError('plan', error, stackTrace);
    }
  }

  void _refreshDaily() {
    if (isDisposed) return;
    try {
      final today = DayKey.of(_clock.now());
      final requirements =
          _preferences?.dailyTierRequirements ??
          const DailyTierRequirements.defaults();
      final heartRootSkillIds = <String>{
        for (final skill in _skillRepository.getAll())
          if (skill.systemKey == 'heart' && skill.parentSkillId == null)
            skill.id,
      };
      final inputs = DailyReportRules.collectRankInputs(
        dayKey: today,
        points: _pointsRepository.entries,
        businessTransactions: _projectTxnRepository?.getAll() ?? const [],
        heartRootSkillIds: heartRootSkillIds,
      );
      final dailyXp = inputs.dailyCharacterXp;
      final dailyProgress = DayTierRules.evaluate(
        dailyXp,
        salesCents: inputs.salesCents,
        heartSkillXp: inputs.heartSkillXp,
        requirements: requirements,
      );
      final snapshotRepo = _dailyRankSnapshotRepository;
      if (snapshotRepo != null) {
        final existing = snapshotRepo.getByDay(today);
        if (existing == null ||
            existing.epicMinSalesCents != requirements.epicMinSalesCents ||
            existing.legendaryMinHeartSkillXp !=
                requirements.legendaryMinHeartSkillXp) {
          unawaited(
            snapshotRepo.save(
              DailyRankSnapshotModel(
                dayKey: today,
                epicMinSalesCents: requirements.epicMinSalesCents,
                legendaryMinHeartSkillXp: requirements.legendaryMinHeartSkillXp,
                recordedAt: _clock.now().millisecondsSinceEpoch,
              ),
            ),
          );
        }
      }
      final streak = StreakRules.calculate(
        activeDayKeys: _pointsRepository.activeDayKeys,
        todayDayKey: today,
      );
      _dailyCharacterXp = dailyXp;
      _dailyProgress = dailyProgress;
      _streak = streak;
      _reportedCalculationErrors.remove('daily');
    } catch (error, stackTrace) {
      // Keep the last known daily snapshot rather than displaying a false
      // zero-day reset while the ledger is temporarily unavailable.
      _reportCalculationError('daily', error, stackTrace);
    }
  }

  void _reportCalculationError(
    String key,
    Object error,
    StackTrace stackTrace,
  ) {
    if (!_reportedCalculationErrors.add(key)) return;
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'life game Home controller',
        context: ErrorDescription('while calculating $key overview'),
      ),
    );
  }

  void _handleTierRequirementsChanged() {
    if (isDisposed) return;
    _refreshDaily();
    notifyListeners();
  }

  @override
  void dispose() {
    _dayBoundaryTimer?.cancel();
    _dayBoundaryTimer = null;
    _preferences?.dailyTierRequirementsListenable.removeListener(
      _handleTierRequirementsChanged,
    );
    unawaited(_progressSubscription.cancel());
    unawaited(_ledgerSubscription.cancel());
    unawaited(_skillSubscription.cancel());
    unawaited(_professionSubscription.cancel());
    unawaited(_characteristicSubscription.cancel());
    unawaited(_goalSubscription.cancel());
    unawaited(_taskPlanSubscription.cancel());
    final txnSub = _projectTxnSubscription;
    if (txnSub != null) unawaited(txnSub.cancel());
    super.dispose();
  }
}
