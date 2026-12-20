import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/domain/focus_rules.dart';

void main() {
  group('Schulte recovery rules', () {
    test('32 seconds scores 83 and restores 8.3 attention points', () {
      final score = FocusRules.schulteScore(elapsedSeconds: 32);

      expect(score, 83);
      expect(FocusRules.recoveryAmount(score), closeTo(8.3, 1e-9));
    });

    test('scores are bounded at both ends', () {
      expect(FocusRules.schulteScore(elapsedSeconds: 25), 100);
      expect(FocusRules.schulteScore(elapsedSeconds: 1000), 0);
    });
  });

  group('Stroop recovery rules', () {
    test('perfect answers at the reference response time score 100', () {
      expect(
        FocusRules.stroopScore(
          correctAnswers: FocusRules.stroopRounds,
          totalRounds: FocusRules.stroopRounds,
          averageMilliseconds: 900,
        ),
        100,
      );
    });

    test('accuracy and response-time penalty are both applied', () {
      final score = FocusRules.stroopScore(
        correctAnswers: 12,
        totalRounds: FocusRules.stroopRounds,
        averageMilliseconds: 1150,
      );

      expect(score, 70);
      expect(FocusRules.recoveryAmount(score), 7);
    });
  });

  test('recover games restore focus at exactly twice the skill XP rate', () {
    expect(FocusRules.skillImprovementAmount(100), 5);
    expect(FocusRules.recoveryAmount(100), 10);
    expect(
      FocusRules.recoveryAmount(83),
      closeTo(FocusRules.skillImprovementAmount(83) * 2, 1e-9),
    );
  });
}
