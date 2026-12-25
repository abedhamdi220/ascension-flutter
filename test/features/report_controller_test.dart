import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/business_hive_adapters.dart';
import 'package:life_game/core/data/local/daily_rank_snapshot_hive_adapter.dart';
import 'package:life_game/core/data/local/plan_hive_adapters.dart';
import 'package:life_game/core/data/repositories/daily_rank_snapshot_repository.dart';
import 'package:life_game/core/domain/day_tier_rules.dart';
import 'package:life_game/core/enums/day_tier_enum.dart';
import 'package:life_game/core/models/daily_rank_snapshot_model.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/data/repositories/attention_repository.dart';
import 'package:life_game/core/data/repositories/goal_repository.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/data/repositories/project_txn_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/enums/points_source_enum.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/models/attention_record_model.dart';
import 'package:life_game/core/models/goal_model.dart';
import 'package:life_game/core/models/points_entry_model.dart';
import 'package:life_game/core/models/project_txn_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/features/report/presentation/controllers/report_controller.dart';

void main() {
  late Directory tempDirectory;
  late Box<PointsEntryModel> pointsBox;
  late Box<AttentionRecordModel> attentionBox;
  late Box<ProjectTxnModel> transactionBox;
  late Box<GoalModel> goalBox;
  late Box<SkillModel> skillBox;
  late Box<DailyRankSnapshotModel> snapshotBox;
  late PointsRepository pointsRepository;
  late AttentionRepository attentionRepository;
  late ProjectTxnRepository transactionRepository;
  late GoalRepository goalRepository;
  late SkillRepository skillRepository;
  late DailyRankSnapshotRepository snapshotRepository;
  late PreferencesManager preferences;
  late GuardedClock clock;
  late ReportController controller;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('life-game-report-');
    Hive.init(tempDirectory.path);
    SharedPreferences.setMockInitialValues({});

    if (!Hive.isAdapterRegistered(HiveTypeIds.pointsEntry)) {
      Hive.registerAdapter(PointsEntryModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.attentionRecord)) {
      Hive.registerAdapter(AttentionRecordModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.projectTxn)) {
      Hive.registerAdapter(ProjectTxnModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.goal)) {
      Hive.registerAdapter(GoalModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.skill)) {
      Hive.registerAdapter(SkillModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.dailyRankSnapshot)) {
      Hive.registerAdapter(DailyRankSnapshotModelAdapter());
    }

    pointsBox = await Hive.openBox<PointsEntryModel>(BoxNames.ledger);
    attentionBox = await Hive.openBox<AttentionRecordModel>(
      BoxNames.attentionLog,
    );
    transactionBox = await Hive.openBox<ProjectTxnModel>(BoxNames.projectTxn);
    goalBox = await Hive.openBox<GoalModel>(BoxNames.goal);
    skillBox = await Hive.openBox<SkillModel>(BoxNames.skill);
    snapshotBox = await Hive.openBox<DailyRankSnapshotModel>(
      BoxNames.dailyRankSnapshot,
    );

    pointsRepository = PointsRepository(pointsBox);
    attentionRepository = AttentionRepository(attentionBox);
    transactionRepository = ProjectTxnRepository(transactionBox);
    goalRepository = GoalRepository(goalBox);
    skillRepository = SkillRepository(skillBox);
    snapshotRepository = DailyRankSnapshotRepository(snapshotBox);
    preferences = await PreferencesManager.create();
    clock = GuardedClock(ManualClock(DateTime(2026, 12, 12, 9)));

    controller = ReportController(
      pointsRepository: pointsRepository,
      attentionRepository: attentionRepository,
      projectTxnRepository: transactionRepository,
      goalRepository: goalRepository,
      skillRepository: skillRepository,
      preferences: preferences,
      clock: clock,
      snapshotRepository: snapshotRepository,
    );
  });

  tearDown(() async {
    controller.dispose();
    await Future<void>.delayed(Duration.zero);
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  Future<void> addYesterdayLedger() async {
    await pointsRepository.save(
      'xp-yesterday',
      PointsEntryModel.fromSource(
        dayKey: '2026-12-11',
        at: DateTime(2026, 12, 11, 14).millisecondsSinceEpoch,
        source: PointsSourceEnum.skillSession,
        skillId: 'foundation-skill',
        skillKindKey: SkillKindEnum.foundation.name,
        skillXp: 2,
        characterXp: 2,
        weight: 1,
      ),
    );
  }

  test('keeps yesterday eligible until its route is accepted', () async {
    await preferences.setLastReportDay('2026-12-10');
    await addYesterdayLedger();

    final results = await Future.wait([
      controller.prepareYesterdayReport(),
      controller.prepareYesterdayReport(),
    ]);

    expect(results, ['2026-12-11', '2026-12-11']);
    expect(preferences.lastReportDay, '2026-12-10');

    // A failed/unavailable Navigator can retry without losing the report.
    expect(await controller.prepareYesterdayReport(), '2026-12-11');
    expect(preferences.lastReportDay, '2026-12-10');

    await controller.markYesterdayReportPresented('2026-12-11');
    expect(preferences.lastReportDay, '2026-12-12');
    expect(await controller.prepareYesterdayReport(), isNull);
  });

  test(
    'marking an older report never moves the checked day backwards',
    () async {
      await preferences.setLastReportDay('2026-12-12');

      await controller.markYesterdayReportPresented('2026-12-10');

      expect(preferences.lastReportDay, '2026-12-12');
    },
  );

  test(
    'does not auto-open a report when yesterday has no points ledger entry',
    () async {
      await preferences.setLastReportDay('2026-12-11');

      expect(await controller.prepareYesterdayReport(), isNull);
      expect(preferences.lastReportDay, '2026-12-12');
    },
  );

  test(
    'report calculations use ledger snapshots and live feature records',
    () async {
      await addYesterdayLedger();
      await skillRepository.save(
        SkillModel.fromKind(
          id: 'foundation-skill',
          kind: SkillKindEnum.foundation,
          name: 'Muscles',
          order: 0,
          remainderSeconds: 0,
          customActivities: const [],
          createdAt: 1,
        ),
      );
      await attentionRepository.save(
        const AttentionRecordModel(
          id: 'attention-yesterday',
          at: 1,
          dayKey: '2026-12-11',
          eventKey: 'spend',
          before: 100,
          after: 72,
          delta: -28,
          detail: 'Deep Reading',
        ),
      );
      await transactionRepository.save(
        const ProjectTxnModel(
          id: 'customer-yesterday',
          projectId: 'project-1',
          typeKey: 'newCustomer',
          amountCents: 0,
          at: 1,
          dayKey: '2026-12-11',
        ),
      );
      await transactionRepository.save(
        const ProjectTxnModel(
          id: 'sale-yesterday',
          projectId: 'project-1',
          typeKey: 'sell',
          amountCents: 12500,
          at: 2,
          dayKey: '2026-12-11',
        ),
      );
      await goalRepository.insert(
        GoalModel(
          id: 'goal-1',
          name: 'Complete the guide',
          description: '',
          startDay: '2026-12-10',
          endDay: '2026-12-12',
          category: 'career',
          priorityKey: 'high',
          createdAt: 1,
          completedAt: DateTime(
            2026,
            12,
            11,
            16,
          ).toUtc().millisecondsSinceEpoch,
        ),
      );

      final report = controller.reportForDay('2026-12-11');
      expect(report.totalCharacterXp, 2);
      expect(report.foundationCharacterXp, 2);
      expect(report.attention, 72);
      expect(report.newCustomers, 1);
      expect(report.salesCents, 12500);
      expect(report.completedGoalNames, ['Complete the guide']);

      // The ledger's kind snapshot survives deletion of the original skill.
      await skillRepository.delete('foundation-skill');
      await controller.refresh();
      final historicalReport = controller.reportForDay('2026-12-11');
      expect(historicalReport.foundationCharacterXp, 2);
    },
  );

  test(
    'keeps historical daily rank frozen when settings change later',
    () async {
      await skillRepository.save(
        SkillModel.fromKind(
          id: 'heart-root',
          kind: SkillKindEnum.foundation,
          systemKey: 'heart',
          name: 'Heart',
          order: 0,
          remainderSeconds: 0,
          customActivities: const [],
          createdAt: 1,
        ),
      );
      await pointsRepository.save(
        'xp-yesterday-legendary',
        PointsEntryModel.fromSource(
          dayKey: '2026-12-11',
          at: DateTime(2026, 12, 11, 14).millisecondsSinceEpoch,
          source: PointsSourceEnum.skillSession,
          skillId: 'heart-root',
          skillKindKey: SkillKindEnum.foundation.name,
          skillXp: 4,
          characterXp: 26,
          weight: 1,
        ),
      );
      await transactionRepository.save(
        const ProjectTxnModel(
          id: 'sale-epic',
          projectId: 'project-1',
          typeKey: 'sell',
          amountCents: 500,
          at: 2,
          dayKey: '2026-12-11',
        ),
      );
      await snapshotRepository.save(
        const DailyRankSnapshotModel(
          dayKey: '2026-12-11',
          epicMinSalesCents: 500,
          legendaryMinHeartSkillXp: 4,
          recordedAt: 100,
        ),
      );

      await preferences.setEpicMinSalesCents(2000);
      await preferences.setLegendaryMinHeartSkillXp(10);
      await controller.refresh();

      final pastReport = controller.reportForDay('2026-12-11');
      expect(pastReport.rank.tier, DayTierEnum.legendary);
      expect(pastReport.rank.requirements.epicMinSalesCents, 500);
      expect(pastReport.rank.requirements.legendaryMinHeartSkillXp, 4);
    },
  );

  test(
    'a missing historical snapshot uses and persists the default requirements',
    () async {
      await preferences.setEpicMinSalesCents(2400);
      await preferences.setLegendaryMinHeartSkillXp(12);

      controller.reportForDay('2026-12-11');
      await pumpEventQueue();

      final snapshot = snapshotRepository.getByDay('2026-12-11');
      expect(snapshot, isNotNull);
      expect(
        snapshot!.epicMinSalesCents,
        DailyTierRequirements.defaults().epicMinSalesCents,
      );
      expect(
        snapshot.legendaryMinHeartSkillXp,
        DailyTierRequirements.defaults().legendaryMinHeartSkillXp,
      );
    },
  );

  test('today snapshot is persisted once and stays frozen without an explicit settings update', () async {
    await preferences.setEpicMinSalesCents(1250);
    await preferences.setLegendaryMinHeartSkillXp(11);

    controller.reportForDay('2026-12-12');
    await pumpEventQueue();

    final initial = snapshotRepository.getByDay('2026-12-12');
    expect(initial, isNotNull);
    expect(initial!.epicMinSalesCents, 1250);
    expect(initial.legendaryMinHeartSkillXp, 11);

    // A later preference change alone must not rewrite a historical report
    // snapshot. SettingsController has a separate explicit same-day update.
    await preferences.setEpicMinSalesCents(3000);
    await preferences.setLegendaryMinHeartSkillXp(25);
    await controller.refresh();
    controller.reportForDay('2026-12-12');
    await pumpEventQueue();

    final frozen = snapshotRepository.getByDay('2026-12-12');
    expect(frozen?.epicMinSalesCents, 1250);
    expect(frozen?.legendaryMinHeartSkillXp, 11);
  });

  test(
    'a failed last-report marker write leaves yesterday eligible for retry',
    () async {
      await preferences.setLastReportDay('2026-12-10');
      await addYesterdayLedger();

      controller.dispose();
      await Future<void>.delayed(Duration.zero);
      controller = ReportController(
        pointsRepository: pointsRepository,
        attentionRepository: attentionRepository,
        projectTxnRepository: transactionRepository,
        goalRepository: goalRepository,
        skillRepository: skillRepository,
        preferences: preferences,
        clock: clock,
        snapshotRepository: snapshotRepository,
        persistLastReportDay: (_) async {
          throw StateError('simulated preferences write failure');
        },
      );

      expect(await controller.prepareYesterdayReport(), '2026-12-11');
      await expectLater(
        controller.markYesterdayReportPresented('2026-12-11'),
        throwsA(isA<StateError>()),
      );

      expect(preferences.lastReportDay, '2026-12-10');
      expect(await controller.prepareYesterdayReport(), '2026-12-11');
    },
  );
}
