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
        final expectedIndex = controller.isColorRound
            ? controller.inkIndex
            : controller.wordIndex;
        controller.chooseInk((expectedIndex + 1) % controller.colorCount);
      }
      expect(controller.correctAnswers, 0);
    });

    test('records all responses and completes only on the fifteenth round', () {
      final controller = StroopController(
        random: Random(17),
        initiallyResumed: true,
      );
      addTearDown(controller.dispose);

      for (var round = 1; round < FocusRules.stroopRounds; round++) {
        final correctIndex = controller.isColorRound
            ? controller.inkIndex
            : controller.wordIndex;
        expect(controller.chooseInk(correctIndex), isFalse);
        expect(controller.roundNumber, round + 1);
      }

      final finalCorrectIndex = controller.isColorRound
          ? controller.inkIndex
          : controller.wordIndex;
      expect(controller.chooseInk(finalCorrectIndex), isTrue);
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
      expect(controller.chooseInk(controller.colorCount), isFalse);

      controller.setAppResumed(false);
      expect(controller.chooseInk(controller.inkIndex), isFalse);
      controller.setAppResumed(true);
      final correctIndex = controller.isColorRound
          ? controller.inkIndex
          : controller.wordIndex;
      expect(controller.chooseInk(correctIndex), isFalse);
      expect(controller.correctAnswers, 1);
    });
  });
}
