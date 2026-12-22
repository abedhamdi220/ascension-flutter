import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/domain/screen_time_accumulator.dart';

void main() {
  group('ScreenTimeAccumulator', () {
    test('counts only active segments across pause and resume', () {
      final accumulator = ScreenTimeAccumulator();
      accumulator.resume(Duration.zero);

      expect(accumulator.elapsed(const Duration(seconds: 12)).inSeconds, 12);

      accumulator.pause(const Duration(seconds: 12));
      expect(accumulator.elapsed(const Duration(seconds: 90)).inSeconds, 12);

      accumulator.resume(const Duration(seconds: 90));
      expect(accumulator.elapsed(const Duration(seconds: 97)).inSeconds, 19);

      accumulator.pause(const Duration(seconds: 97));
      expect(accumulator.elapsed(const Duration(seconds: 120)).inSeconds, 19);
    });

    test(
      'does not add negative elapsed time when the clock source regresses',
      () {
        final accumulator = ScreenTimeAccumulator();
        accumulator.resume(const Duration(seconds: 10));
        accumulator.pause(const Duration(seconds: 8));

        expect(accumulator.elapsed(const Duration(seconds: 9)).inSeconds, 0);
      },
    );

    test('reset clears completed and active segments', () {
      final accumulator = ScreenTimeAccumulator();
      accumulator.resume(Duration.zero);
      accumulator.pause(const Duration(seconds: 5));
      accumulator.resume(const Duration(seconds: 10));
      accumulator.reset();

      expect(accumulator.elapsed(const Duration(seconds: 30)), Duration.zero);
      expect(accumulator.isRunning, isFalse);
    });
  });
}
