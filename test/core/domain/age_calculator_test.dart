import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/domain/age_calculator.dart';

void main() {
  group('AgeCalculator.ageOn', () {
    test('does not increment age before the birthday', () {
      expect(
        AgeCalculator.ageOn(DateTime(2000, 6, 15), DateTime(2026, 6, 14)),
        25,
      );
    });

    test('increments age on the birthday and ignores time-of-day', () {
      expect(
        AgeCalculator.ageOn(
          DateTime(2000, 6, 15, 23, 59),
          DateTime(2026, 6, 15, 0, 1),
        ),
        26,
      );
    });

    test('handles a February 29 birthday in a non-leap year consistently', () {
      final birthDate = DateTime(2000, 2, 29);

      expect(AgeCalculator.ageOn(birthDate, DateTime(2025, 2, 28)), 24);
      expect(AgeCalculator.ageOn(birthDate, DateTime(2025, 3, 1)), 25);
    });

    test('rejects a future birth date and the nullable API returns null', () {
      final birthDate = DateTime(2026, 12, 24);
      final referenceDate = DateTime(2026, 12, 23);

      expect(
        () => AgeCalculator.ageOn(birthDate, referenceDate),
        throwsArgumentError,
      );
      expect(AgeCalculator.tryAgeOn(birthDate, referenceDate), isNull);
    });

    test('returns zero for a same-day birth date', () {
      final date = DateTime(2026, 12, 23, 18);
      expect(AgeCalculator.ageOn(date, DateTime(2026, 12, 23)), 0);
    });
  });

  group('AgeCalculator day keys', () {
    test('round-trips a date using a zero-padded canonical key', () {
      final date = DateTime(2004, 3, 7);
      const key = '2004-03-07';

      expect(AgeCalculator.toDayKey(date), key);
      expect(AgeCalculator.fromDayKey(key), DateTime(2004, 3, 7));
    });

    test(
      'rejects malformed and impossible dates instead of normalizing them',
      () {
        for (final value in [
          '',
          '2026/12/23',
          '26-12-23',
          '2026-2-03',
          '2026-02-30',
          '2026-13-01',
          '2026-00-10',
          '2026-12-00',
          '2026-12-23-extra',
        ]) {
          expect(
            () => AgeCalculator.fromDayKey(value),
            throwsFormatException,
            reason: 'Expected "$value" to be rejected',
          );
          expect(AgeCalculator.tryFromDayKey(value), isNull);
        }
      },
    );

    test('nullable parser accepts valid canonical keys', () {
      expect(AgeCalculator.tryFromDayKey('2024-02-29'), DateTime(2024, 2, 29));
      expect(AgeCalculator.tryFromDayKey('2025-02-29'), isNull);
    });
  });
}
