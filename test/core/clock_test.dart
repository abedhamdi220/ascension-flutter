import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/clock.dart';

void main() {
  group('ManualClock', () {
    test('set replaces the current time and advance moves it relatively', () {
      final clock = ManualClock(DateTime(2026, 12, 23, 10));
      clock.advance(const Duration(minutes: 30));
      expect(clock.now(), DateTime(2026, 12, 23, 10, 30));

      clock.set(DateTime(2027, 1, 1));
      expect(clock.now(), DateTime(2027, 1, 1));
    });
  });

  group('GuardedClock', () {
    test('does not move backward after a timestamp has been stamped', () {
      final base = ManualClock(DateTime(2026, 12, 23, 12));
      final clock = GuardedClock(base);

      expect(clock.stamp(), DateTime(2026, 12, 23, 12));
      base.set(DateTime(2026, 12, 23, 11));

      expect(clock.now(), DateTime(2026, 12, 23, 12));
      expect(clock.stamp(), DateTime(2026, 12, 23, 12));
    });

    test('restore only advances the saved floor', () {
      final base = ManualClock(DateTime(2026, 12, 20));
      final clock = GuardedClock(base);

      clock.restore(DateTime(2026, 12, 22));
      clock.restore(DateTime(2026, 12, 21));
      expect(clock.lastKnownAt, DateTime(2026, 12, 22));

      clock.restore(DateTime(2026, 12, 24));
      expect(clock.lastKnownAt, DateTime(2026, 12, 24));
      expect(clock.now(), DateTime(2026, 12, 24));
    });

    test('a future base clock advances beyond the restored floor', () {
      final base = ManualClock(DateTime(2026, 12, 23));
      final clock = GuardedClock(base, lastKnownAt: DateTime(2026, 12, 22));

      base.advance(const Duration(seconds: 1));
      expect(clock.now(), DateTime(2026, 12, 23, 0, 0, 1));
    });
  });

  group('DayKey', () {
    test('uses local calendar date and pads month and day', () {
      expect(DayKey.of(DateTime(2026, 3, 7, 23, 59)), '2026-03-07');
    });

    test('parses leap days and rejects non-canonical or impossible keys', () {
      expect(DayKey.parse('2024-02-29'), DateTime(2024, 2, 29));

      for (final value in [
        '2024-2-09',
        '2024/02/09',
        '2025-02-29',
        '2026-04-31',
        '0000-01-01',
        '2026-00-01',
        '2026-12-32',
      ]) {
        expect(
          () => DayKey.parse(value),
          throwsFormatException,
          reason: 'Expected "$value" to be rejected',
        );
      }
    });

    test('shifts across month, year, and leap-day boundaries', () {
      expect(DayKey.shift('2026-12-31', 1), '2027-01-01');
      expect(DayKey.shift('2024-02-28', 1), '2024-02-29');
      expect(DayKey.shift('2024-03-01', -1), '2024-02-29');
    });

    test(
      'daysBetween is signed and independent of daylight-saving offsets',
      () {
        expect(DayKey.daysBetween('2026-12-20', '2026-12-23'), 3);
        expect(DayKey.daysBetween('2026-12-23', '2026-12-20'), -3);
        expect(DayKey.daysBetween('2026-12-23', '2026-12-23'), 0);
      },
    );
  });
}
