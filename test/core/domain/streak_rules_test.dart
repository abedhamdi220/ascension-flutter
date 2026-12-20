import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/domain/streak_rules.dart';

void main() {
  test('counts active days and preserves one grace day in the window', () {
    final result = StreakRules.calculate(
      activeDayKeys: const [
        '2026-12-01',
        '2026-12-02',
        '2026-12-04',
        '2026-12-05',
        '2026-12-06',
        '2026-12-07',
      ],
      todayDayKey: '2026-12-07',
    );

    expect(result.current, 6);
    expect(result.best, 6);
  });

  test('breaks after two missed days but retains the best streak', () {
    final result = StreakRules.calculate(
      activeDayKeys: const [
        '2026-12-01',
        '2026-12-02',
        '2026-12-05',
        '2026-12-06',
      ],
      todayDayKey: '2026-12-06',
    );

    expect(result.current, 2);
    expect(result.best, 2);
  });

  test(
    'supports a one-day grace period without counting that day as earned',
    () {
      final result = StreakRules.calculate(
        activeDayKeys: const ['2026-12-01', '2026-12-03'],
        todayDayKey: '2026-12-03',
      );
      expect(result.current, 2);
      expect(result.best, 2);
    },
  );

  test('renews the grace day after seven full calendar days', () {
    final result = StreakRules.calculate(
      activeDayKeys: const [
        '2026-12-01',
        '2026-12-03',
        '2026-12-04',
        '2026-12-05',
        '2026-12-06',
        '2026-12-07',
        '2026-12-08',
        '2026-12-10',
      ],
      todayDayKey: '2026-12-10',
    );

    // Dec 2 is the first grace day. Dec 9 is exactly seven days later, so
    // the prior grace has expired and Dec 9 may be used without a reset.
    expect(result.current, 8);
    expect(result.best, 8);
  });

  test('ignores invalid and future days and returns zero with no activity', () {
    expect(
      StreakRules.calculate(
        activeDayKeys: const ['not-a-day', '2026-12-20'],
        todayDayKey: '2026-12-10',
      ).current,
      0,
    );
    expect(
      StreakRules.calculate(
        activeDayKeys: const [],
        todayDayKey: '2026-12-10',
      ).best,
      0,
    );
  });
}
