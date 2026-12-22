import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/domain/daily_report_rules.dart';
import 'package:life_game/core/domain/day_tier_rules.dart';
import 'package:life_game/core/enums/day_tier_enum.dart';
import 'package:life_game/core/enums/attention_zone_enum.dart';
import 'package:life_game/core/enums/project_txn_type_enum.dart';
import 'package:life_game/core/enums/points_source_enum.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/models/attention_record_model.dart';
import 'package:life_game/core/models/goal_model.dart';
import 'package:life_game/core/models/points_entry_model.dart';
import 'package:life_game/core/models/project_txn_model.dart';

void main() {
  const day = '2026-12-10';

  PointsEntryModel point({
    required String id,
    required String dayKey,
    required String skillId,
    required int xp,
    String? skillKindKey,
  }) => PointsEntryModel(
    dayKey: dayKey,
    at: DateTime(2026, 12, 10, 12).millisecondsSinceEpoch + id.length,
    sourceKey: 'skillSession',
    skillId: skillId,
    skillKindKey: skillKindKey,
    skillXp: xp,
    characterXp: xp,
    weight: 1,
  );

  AttentionRecordModel attention({
    required String id,
    required String dayKey,
    required int at,
    required double after,
  }) => AttentionRecordModel(
    id: id,
    at: at,
    dayKey: dayKey,
    eventKey: 'spend',
    before: after + 5,
    after: after,
    delta: -5,
    detail: 'Deep Reading',
  );

  ProjectTxnModel transaction({
    required String id,
    required String type,
    required int amount,
  }) => ProjectTxnModel(
    id: id,
    projectId: 'project-1',
    typeKey: type,
    amountCents: amount,
    at: 1,
    dayKey: day,
  );

  test(
    'calculates XP, feature progress, focus, business and completed goals',
    () {
      final completedAt = DateTime(
        2026,
        12,
        10,
        18,
      ).toUtc().millisecondsSinceEpoch;
      const goal = GoalModel(
        id: 'goal-1',
        name: 'Launch the course',
        description: '',
        startDay: day,
        endDay: '2026-12-20',
        category: 'career',
        priorityKey: 'high',
        createdAt: 1,
      );

      final report = DailyReportRules.calculate(
        dayKey: day,
        points: [
          point(
            id: 'foundation',
            dayKey: day,
            skillId: 'skill-foundation',
            xp: 3,
          ),
          point(
            id: 'profession',
            dayKey: day,
            skillId: 'skill-profession',
            xp: 5,
          ),
          point(
            id: 'previous-day',
            dayKey: '2026-12-09',
            skillId: 'skill-foundation',
            xp: 20,
          ),
        ],
        attentionRecords: [
          attention(id: 'old-focus', dayKey: '2026-12-09', at: 10, after: 70),
          attention(id: 'today-focus', dayKey: day, at: 20, after: 55),
          attention(
            id: 'future-focus',
            dayKey: '2026-12-11',
            at: 30,
            after: 90,
          ),
        ],
        businessTransactions: [
          transaction(
            id: 'customer-1',
            type: ProjectTxnTypeEnum.newCustomer.name,
            amount: 0,
          ),
          transaction(
            id: 'customer-2',
            type: ProjectTxnTypeEnum.newCustomer.name,
            amount: 0,
          ),
          transaction(
            id: 'sale-1',
            type: ProjectTxnTypeEnum.sell.name,
            amount: 25000,
          ),
          transaction(
            id: 'sale-2',
            type: ProjectTxnTypeEnum.sell.name,
            amount: 15000,
          ),
          transaction(
            id: 'purchase',
            type: ProjectTxnTypeEnum.purchase.name,
            amount: 5000,
          ),
        ],
        goals: [goal.copyWith(completedAt: completedAt)],
        skillKindsById: const {
          'skill-foundation': SkillKindEnum.foundation,
          'skill-profession': SkillKindEnum.profession,
        },
      );

      expect(report.totalCharacterXp, 8);
      expect(report.rank.tier.name, 'bronze');
      expect(report.foundationCharacterXp, 3);
      expect(report.professionCharacterXp, 5);
      expect(report.attention, 55);
      expect(report.attentionZone, AttentionZoneEnum.fragmented);
      expect(report.newCustomers, 2);
      expect(report.salesCents, 40000);
      expect(report.completedGoalNames, ['Launch the course']);
    },
  );

  test(
    'keeps historical feature XP classification after its skill is deleted',
    () {
      final report = DailyReportRules.calculate(
        dayKey: day,
        points: [
          point(
            id: 'deleted-foundation-skill',
            dayKey: day,
            skillId: 'removed-skill',
            xp: 4,
            skillKindKey: SkillKindEnum.foundation.name,
          ),
        ],
        attentionRecords: const [],
        businessTransactions: const [],
        goals: const [],
        skillKindsById: const {},
      );

      expect(report.totalCharacterXp, 4);
      expect(report.foundationCharacterXp, 4);
      expect(report.professionCharacterXp, 0);
    },
  );

  test('carries the previous attention value forward on a quiet day', () {
    final report = DailyReportRules.calculate(
      dayKey: day,
      points: const [],
      attentionRecords: [
        attention(id: 'yesterday', dayKey: '2026-12-09', at: 10, after: 64),
        attention(id: 'tomorrow', dayKey: '2026-12-11', at: 30, after: 20),
      ],
      businessTransactions: const [],
      goals: const [],
      skillKindsById: const {},
    );

    expect(report.attention, 64);
    expect(report.attentionZone, AttentionZoneEnum.sustained);
    expect(report.totalCharacterXp, 0);
    expect(report.rank.tier.name, 'blackIron');
  });

  test('ignores malformed attention and business records without corrupting the report', () {
    final report = DailyReportRules.calculate(
      dayKey: day,
      points: const [],
      attentionRecords: [
        attention(
          id: 'valid-yesterday',
          dayKey: '2026-12-09',
          at: 10,
          after: 64,
        ),
        attention(id: 'invalid-date', dayKey: '2026-13-40', at: 20, after: 5),
        attention(id: 'invalid-time', dayKey: day, at: 0, after: 1),
      ],
      businessTransactions: [
        transaction(
          id: 'invalid-sale',
          type: ProjectTxnTypeEnum.sell.name,
          amount: -500,
        ),
        transaction(
          id: 'invalid-customer',
          type: ProjectTxnTypeEnum.newCustomer.name,
          amount: 100,
        ),
      ],
      goals: const [],
      skillKindsById: const {},
    );

    expect(report.attention, 64);
    expect(report.newCustomers, 0);
    expect(report.salesCents, 0);
  });

  test(
    'ignores invalid XP rows when calculating reports and available days',
    () {
      final invalidDate = PointsEntryModel(
        dayKey: '2026-13-40',
        at: 1,
        sourceKey: PointsSourceEnum.skillSession.name,
        skillId: 'skill-foundation',
        skillKindKey: SkillKindEnum.foundation.name,
        skillXp: 9,
        characterXp: 9,
        weight: 1,
      );
      final negativeCharacterXp = PointsEntryModel(
        dayKey: day,
        at: 2,
        sourceKey: PointsSourceEnum.skillSession.name,
        skillId: 'skill-foundation',
        skillKindKey: SkillKindEnum.foundation.name,
        skillXp: 9,
        characterXp: -9,
        weight: 1,
      );
      final valid = point(
        id: 'valid',
        dayKey: day,
        skillId: 'skill-foundation',
        xp: 2,
        skillKindKey: SkillKindEnum.foundation.name,
      );

      final report = DailyReportRules.calculate(
        dayKey: day,
        points: [invalidDate, negativeCharacterXp, valid],
        attentionRecords: const [],
        businessTransactions: const [],
        goals: const [],
        skillKindsById: const {},
      );

      expect(report.totalCharacterXp, 2);
      expect(report.foundationCharacterXp, 2);
      expect(
        DailyReportRules.availableDayKeys(
          points: [invalidDate, negativeCharacterXp, valid],
          todayDayKey: day,
        ),
        [day],
      );
      expect(
        DailyReportRules.yesterdayToPresent(
          points: [invalidDate],
          todayDayKey: '2026-12-11',
          lastCheckedDayKey: '2026-12-10',
        ),
        isNull,
      );
    },
  );

  test('ignores zero-value money transactions while preserving zero-value customers', () {
    final report = DailyReportRules.calculate(
      dayKey: day,
      points: const [],
      attentionRecords: const [],
      businessTransactions: [
        transaction(
          id: 'zero-sale',
          type: ProjectTxnTypeEnum.sell.name,
          amount: 0,
        ),
        transaction(
          id: 'zero-purchase',
          type: ProjectTxnTypeEnum.purchase.name,
          amount: 0,
        ),
        transaction(
          id: 'customer',
          type: ProjectTxnTypeEnum.newCustomer.name,
          amount: 0,
        ),
        transaction(
          id: 'sale',
          type: ProjectTxnTypeEnum.sell.name,
          amount: 2500,
        ),
      ],
      goals: const [],
      skillKindsById: const {},
    );

    expect(report.newCustomers, 1);
    expect(report.salesCents, 2500);
  });

  test(
    'report list covers the first ledger day through today, newest first',
    () {
      final days = DailyReportRules.availableDayKeys(
        points: [
          point(
            id: 'a',
            dayKey: '2026-12-08',
            skillId: 'skill-foundation',
            xp: 1,
          ),
          point(
            id: 'b',
            dayKey: '2026-12-10',
            skillId: 'skill-foundation',
            xp: 1,
          ),
        ],
        todayDayKey: '2026-12-11',
      );
      expect(days, ['2026-12-11', '2026-12-10', '2026-12-09', '2026-12-08']);
    },
  );

  test('yesterday is offered only once for a new day and only with XP ledger activity', () {
    final entries = [
      point(
        id: 'yesterday',
        dayKey: '2026-12-09',
        skillId: 'skill-foundation',
        xp: 1,
      ),
    ];
    expect(
      DailyReportRules.yesterdayToPresent(
        points: entries,
        todayDayKey: '2026-12-10',
        lastCheckedDayKey: '2026-12-09',
      ),
      '2026-12-09',
    );
    expect(
      DailyReportRules.yesterdayToPresent(
        points: entries,
        todayDayKey: '2026-12-10',
        lastCheckedDayKey: '2026-12-10',
      ),
      isNull,
    );
    expect(
      DailyReportRules.yesterdayToPresent(
        points: const [],
        todayDayKey: '2026-12-10',
        lastCheckedDayKey: '2026-12-09',
      ),
      isNull,
    );
    expect(
      DailyReportRules.yesterdayToPresent(
        points: entries,
        todayDayKey: '2026-12-08',
        lastCheckedDayKey: '2026-12-09',
      ),
      isNull,
    );
  });

  test(
    'counts heartSkillXp strictly from root heart skill XP and gates Legendary',
    () {
      final heartPoints = PointsEntryModel.fromSource(
        dayKey: day,
        at: DateTime(2026, 12, 10, 10).millisecondsSinceEpoch,
        source: PointsSourceEnum.skillSession,
        skillId: 'heart-root',
        skillKindKey: SkillKindEnum.foundation.name,
        skillXp: 4,
        characterXp: 1,
        weight: 1,
      );
      final childHeartPoints = PointsEntryModel.fromSource(
        dayKey: day,
        at: DateTime(2026, 12, 10, 11).millisecondsSinceEpoch,
        source: PointsSourceEnum.skillSession,
        skillId: 'heart-child',
        skillKindKey: SkillKindEnum.foundation.name,
        skillXp: 10,
        characterXp: 25,
        weight: 1,
      );
      final sale = transaction(
        id: 'sale-epic',
        type: ProjectTxnTypeEnum.sell.name,
        amount: 500,
      );

      final report = DailyReportRules.calculate(
        dayKey: day,
        points: [heartPoints, childHeartPoints],
        attentionRecords: const [],
        businessTransactions: [sale],
        goals: const [],
        skillKindsById: const {
          'heart-root': SkillKindEnum.foundation,
          'heart-child': SkillKindEnum.foundation,
        },
        heartRootSkillIds: const {'heart-root'},
        tierRequirements: const DailyTierRequirements(
          epicMinSalesCents: 500,
          legendaryMinHeartSkillXp: 4,
        ),
      );

      expect(report.heartSkillXp, 4);
      expect(report.totalCharacterXp, 26);
      expect(report.salesCents, 500);
      expect(report.rank.tier, DayTierEnum.legendary);
    },
  );
}
