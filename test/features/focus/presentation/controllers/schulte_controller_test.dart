import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/domain/focus_rules.dart';
import 'package:life_game/features/focus/presentation/controllers/schulte_controller.dart';

void main() {
  group('SchulteController', () {
    test('creates a shuffled board containing each number exactly once', () {
      final controller = SchulteController(
        random: Random(7),
        initiallyResumed: false,
      );
      addTearDown(controller.dispose);

      expect(controller.numbers, hasLength(FocusRules.schulteCellCount));
      expect(
        controller.numbers.toSet(),
        Set<int>.from(
          List<int>.generate(FocusRules.schulteCellCount, (i) => i + 1),
        ),
      );
    });

    test('rejects out-of-order taps and advances only the expected number', () {
      final controller = SchulteController(
        random: Random(11),
        initiallyResumed: true,
      );
      addTearDown(controller.dispose);

      expect(controller.selectNumber(2), isFalse);
      expect(controller.nextNumber, 1);
      expect(controller.selectNumber(1), isFalse);
      expect(controller.nextNumber, 2);
    });

    test('completes exactly after the final number and ignores later taps', () {
      final controller = SchulteController(
        random: Random(23),
        initiallyResumed: true,
      );
      addTearDown(controller.dispose);

      for (var number = 1; number < FocusRules.schulteCellCount; number++) {
        expect(controller.selectNumber(number), isFalse);
      }

      expect(controller.selectNumber(FocusRules.schulteCellCount), isTrue);
      expect(controller.isComplete, isTrue);
      expect(controller.isFinishing, isTrue);
      expect(controller.nextNumber, FocusRules.schulteCellCount);
      expect(controller.selectNumber(FocusRules.schulteCellCount), isFalse);
    });

    test('does not accept input while the application is paused', () {
      final controller = SchulteController(
        random: Random(29),
        initiallyResumed: false,
      );
      addTearDown(controller.dispose);

      expect(controller.selectNumber(1), isFalse);
      expect(controller.nextNumber, 1);

      controller.setAppResumed(true);
      expect(controller.selectNumber(1), isFalse);
      expect(controller.nextNumber, 2);
    });
  });
}
