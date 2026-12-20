import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/features/business/presentation/utils/business_formatters.dart';

void main() {
  group('BusinessFormatters.parseCents', () {
    test('accepts whole dollars and up to two decimal places', () {
      expect(BusinessFormatters.parseCents('125'), 12500);
      expect(BusinessFormatters.parseCents('125.5'), 12550);
      expect(BusinessFormatters.parseCents('125.05'), 12505);
    });

    test('accepts correctly grouped amounts and optional dollar sign', () {
      expect(BusinessFormatters.parseCents('1,234.56'), 123456);
      expect(BusinessFormatters.parseCents('\$ 9,999,999.99'), 999999999);
    });

    test('rejects malformed, negative, zero-decimal precision and over-limit input', () {
      expect(BusinessFormatters.parseCents('-1'), isNull);
      expect(BusinessFormatters.parseCents('1.234'), isNull);
      expect(BusinessFormatters.parseCents('12,34'), isNull);
      expect(BusinessFormatters.parseCents('0.001'), isNull);
      expect(BusinessFormatters.parseCents('10,000,000'), isNull);
      expect(BusinessFormatters.parseCents(''), isNull);
    });
  });
}
