import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/domain/stats_rules.dart';
import 'package:life_game/core/enums/project_txn_type_enum.dart';
import 'package:life_game/core/enums/points_source_enum.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/enums/stats_period_enum.dart';
import 'package:life_game/core/models/goal_model.dart';
import 'package:life_game/core/models/points_entry_model.dart';
import 'package:life_game/core/models/project_txn_model.dart';
import 'package:life_game/core/models/session_model.dart';

void main() {
  group('StatsRules period windows', () {
    test('week is seven days including today and previous seven days', () {
      final range = StatsRules.rangeFor(StatsPeriodEnum.week, '2026-12-12');
      expect(range.startDay, '2026-12-06');
      expect(range.endDay, '2026-12-12');
      expect(range.previousStartDay, '2026-11-29');
      expect(range.previousEndDay, '2026-12-05');
      expect(range.buckets, hasLength(7));
    });

    test('month is thirty days in six five-day buckets', () {
      final range = StatsRules.rangeFor(StatsPeriodEnum.month, '2026-12-12');
      expect(range.startDay, '2026-11-13');
      expect(range.endDay, '2026-12-12');
      expect(range.previousStartDay, '2026-10-14');
      expect(range.previousEndDay, '2026-11-12');
      expect(range.buckets, hasLength(6));
      expect(range.buckets.first.endDay, '2026-11-17');
      expect(range.buckets.last.endDay, '2026-12-12');
    });

    test('uses calendar days correctly across leap February', () {
      final range = StatsRules.rangeFor(StatsPeriodEnum.month, '2024-03-01');
      expect(range.startDay, '2024-02-01');
      expect(range.endDay, '2024-03-01');
      expect(range.previousStartDay, '2024-01-02');
      expect(range.previousEndDay, '2024-01-31');
      expect(range.buckets.first.startDay, '2024-02-01');
      expect(range.buckets.last.endDay, '2024-03-01');
    });

    test('year covers the last twelve calendar months and prior twelve', () {
      final range = StatsRules.rangeFor(StatsPeriodEnum.year, '2026-12-12');
      expect(range.startDay, '2026-01-01');
      expect(range.endDay, '2026-12-12');
      expect(range.previousStartDay, '2025-01-01');
      expect(range.previousEndDay, '2025-12-31');
      expect(range.buckets, hasLength(12));
      expect(range.buckets.first.label, 'Jan');
      expect(range.buckets.last.label, 'Dec');
    });
  });

  group('StatsRules calculations', () {
    test(
      'calculates focus, profession learning, XP, fitness, business and goals',
      () {
        final sessions = [
          _session(
            id: 'f',
            skillId: 'f1',
            kind: 'foundation',
            day: '2026-12-11',
            seconds: 3600,
          ),
          _session(
            id: 'p',
            skillId: 'p1',
            kind: 'profession',
            day: '2026-12-12',
            seconds: 1800,
          ),
          _session(
            id: 'old',
            skillId: 'f1',
            kind: 'foundation',
            day: '2026-12-04',
            seconds: 7200,
          ),
        ];
        final points = [
          _point(skillId: 'f1', kind: 'foundation', day: '2026-12-11', xp: 50),
          _point(skillId: 'p1', kind: 'profession', day: '2026-12-12', xp: 25),
          _point(skillId: 'f1', kind: 'foundation', day: '2026-12-04', xp: 20),
        ];
        final transactions = [
          _transaction('sell', ProjectTxnTypeEnum.sell, 12000, '2026-12-12'),
          _transaction(
            'promote',
            ProjectTxnTypeEnum.promote,
            3000,
            '2026-12-11',
          ),
          _transaction(
            'purchase',
            ProjectTxnTypeEnum.purchase,
            2000,
            '2026-12-10',
          ),
          _transaction(
            'customer',
            ProjectTxnTypeEnum.newCustomer,
            0,
            '2026-12-12',
          ),
          _transaction('old-sale', ProjectTxnTypeEnum.sell, 9000, '2026-12-04'),
        ];
        final goals = [
          GoalModel(
            id: 'goal-current',
            name: 'Current',
            description: '',
            startDay: '2026-12-01',
            endDay: '2026-12-31',
            category: 'career',
            priorityKey: 'high',
            createdAt: 1,
            completedAt: DateTime(
              2026,
              12,
              12,
              12,
            ).toUtc().millisecondsSinceEpoch,
          ),
          GoalModel(
            id: 'goal-old',
            name: 'Old',
            description: '',
            startDay: '2026-11-01',
            endDay: '2026-11-30',
            category: 'career',
            priorityKey: 'low',
            createdAt: 1,
            completedAt: DateTime(
              2026,
              11,
              15,
              12,
            ).toUtc().millisecondsSinceEpoch,
          ),
        ];

        final result = StatsRules.calculate(
          period: StatsPeriodEnum.week,
          todayDayKey: '2026-12-12',
          sessions: sessions,
          points: points,
          transactions: transactions,
          goals: goals,
          skillKindsById: const {},
        );

        expect(result.focusHours, 1.5);
        expect(result.learningHours, 0.5);
        expect(result.skillXp, 75);
        expect(result.fitnessChangePercent, 150);
        expect(result.businessGrowthCents, 7000);
        expect(result.completedGoals, 1);
        expect(result.focusHoursByBucket, hasLength(7));
      },
    );

    test('fitness change is unavailable when previous period is zero', () {
      final result = StatsRules.calculate(
        period: StatsPeriodEnum.week,
        todayDayKey: '2026-12-12',
        sessions: const [],
        points: [
          _point(skillId: 'f1', kind: 'foundation', day: '2026-12-12', xp: 4),
        ],
        transactions: const [],
        goals: const [],
        skillKindsById: const {},
      );
      expect(result.fitnessChangePercent, isNull);
    });

    test('quarantines malformed sessions, points and transactions', () {
      final result = StatsRules.calculate(
        period: StatsPeriodEnum.week,
        todayDayKey: '2026-12-12',
        sessions: [
          _session(
            id: 'valid',
            skillId: 'f1',
            kind: 'foundation',
            day: '2026-12-12',
            seconds: 3600,
          ),
          const SessionModel(
            id: '',
            skillId: 'f1',
            dayKey: '2026-12-12',
            startedAt: 10,
            endedAt: 3610,
            activeSeconds: 3600,
            weight: 1,
            skillXp: 6,
            characterXp: 6,
          ),
        ],
        points: [
          _point(skillId: 'f1', kind: 'foundation', day: '2026-12-12', xp: 5),
          const PointsEntryModel(
            dayKey: '2026-12-12',
            at: 10,
            sourceKey: 'skillSession',
            skillId: 'f1',
            skillKindKey: 'foundation',
            skillXp: 50,
            characterXp: -50,
            weight: 1,
          ),
        ],
        transactions: [
          _transaction(
            'valid-sale',
            ProjectTxnTypeEnum.sell,
            1200,
            '2026-12-12',
          ),
          _transaction('zero-sale', ProjectTxnTypeEnum.sell, 0, '2026-12-12'),
          _transaction(
            'zero-purchase',
            ProjectTxnTypeEnum.purchase,
            0,
            '2026-12-12',
          ),
        ],
        goals: const [],
        skillKindsById: const {},
      );

      expect(result.focusHours, 1);
      expect(result.skillXp, 5);
      expect(result.businessGrowthCents, 1200);
    });

    test('legacy sessions use current skill kind only as a fallback', () {
      final result = StatsRules.calculate(
        period: StatsPeriodEnum.week,
        todayDayKey: '2026-12-12',
        sessions: [
          const SessionModel(
            id: 'legacy',
            skillId: 'p1',
            dayKey: '2026-12-12',
            startedAt: 10,
            endedAt: 3610,
            activeSeconds: 3600,
            weight: 1,
            skillXp: 6,
            characterXp: 6,
          ),
        ],
        points: const [],
        transactions: const [],
        goals: const [],
        skillKindsById: const {'p1': SkillKindEnum.profession},
      );
      expect(result.focusHours, 1);
      expect(result.learningHours, 1);
    });
  });
}

SessionModel _session({
  required String id,
  required String skillId,
  required String kind,
  required String day,
  required int seconds,
}) => SessionModel(
  id: id,
  skillId: skillId,
  skillKindKey: kind,
  dayKey: day,
  startedAt: DateTime(2026, 12, 1).millisecondsSinceEpoch,
  endedAt: DateTime(2026, 12, 1).millisecondsSinceEpoch + seconds * 1000,
  activeSeconds: seconds,
  weight: 1,
  skillXp: seconds ~/ 600,
  characterXp: seconds ~/ 600,
);

PointsEntryModel _point({
  required String skillId,
  required String kind,
  required String day,
  required int xp,
}) => PointsEntryModel.fromSource(
  dayKey: day,
  at: DateTime(2026, 12, 1).millisecondsSinceEpoch + 100,
  source: PointsSourceEnum.skillSession,
  skillId: skillId,
  skillKindKey: kind,
  skillXp: xp,
  characterXp: xp,
  weight: 1,
);

ProjectTxnModel _transaction(
  String id,
  ProjectTxnTypeEnum type,
  int amount,
  String day,
) => ProjectTxnModel(
  id: id,
  projectId: 'project',
  typeKey: type.name,
  amountCents: amount,
  at: DateTime(2026, 12, 1).millisecondsSinceEpoch + 100,
  dayKey: day,
);
