import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/domain/focus_rules.dart';
import 'package:life_game/features/focus/presentation/controllers/stroop_controller.dart';

void main() {
  group('StroopController', () {
    test('always generates a word and ink color that differ', () {
      final controller = StroopController(
        random: Random(13),
        initiallyResumed: true,
      );
      addTearDown(controller.dispose);

      for (var round = 0; round < FocusRules.stroopRounds; round++) {
        expect(controller.wordIndex, isNot(controller.inkIndex));
        controller.chooseInk((controller.inkIndex + 1) % 4);
      }
      expect(controller.correctAnswers, 0);
    });

    test('records ten responses and completes only on the tenth round', () {
      final controller = StroopController(
        random: Random(17),
        initiallyResumed: true,
      );
      addTearDown(controller.dispose);

      for (var round = 1; round < FocusRules.stroopRounds; round++) {
        expect(controller.chooseInk(controller.inkIndex), isFalse);
        expect(controller.roundNumber, round + 1);
      }

      expect(controller.chooseInk(controller.inkIndex), isTrue);
      expect(controller.isComplete, isTrue);
      expect(controller.correctAnswers, FocusRules.stroopRounds);
      expect(controller.totalRounds, FocusRules.stroopRounds);
      expect(controller.averageResponseMilliseconds, greaterThanOrEqualTo(0));
      expect(controller.chooseInk(controller.inkIndex), isFalse);
    });

    test('rejects invalid colors and input while paused', () {
      final controller = StroopController(
        random: Random(31),
        initiallyResumed: true,
      );
      addTearDown(controller.dispose);

      expect(controller.chooseInk(-1), isFalse);
      expect(controller.chooseInk(4), isFalse);

      controller.setAppResumed(false);
      expect(controller.chooseInk(controller.inkIndex), isFalse);
      controller.setAppResumed(true);
      expect(controller.chooseInk(controller.inkIndex), isFalse);
      expect(controller.correctAnswers, 1);
    });
  });
}
