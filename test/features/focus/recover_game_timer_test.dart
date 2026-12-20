import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/features/focus/presentation/timing/recover_game_timer.dart';

void main() {
  group('RecoverGameTimer', () {
    test(
      'does not count time while paused and resumes accumulated time',
      () async {
        final timer = RecoverGameTimer();

        timer.resume();
        await Future<void>.delayed(const Duration(milliseconds: 40));
        timer.pause();
        final pausedElapsed = timer.elapsed;

        await Future<void>.delayed(const Duration(milliseconds: 80));
        expect(timer.elapsed, pausedElapsed);
        expect(timer.isRunning, isFalse);

        timer.resume();
        await Future<void>.delayed(const Duration(milliseconds: 40));
        timer.pause();

        expect(timer.elapsed, greaterThan(pausedElapsed));
        expect(timer.isRunning, isFalse);
      },
    );

    test('restart resets a round and starts timing immediately', () async {
      final timer = RecoverGameTimer();
      timer.resume();
      await Future<void>.delayed(const Duration(milliseconds: 60));
      timer.pause();
      final previousRoundElapsed = timer.elapsed;

      timer.restart();

      expect(timer.isRunning, isTrue);
      expect(timer.elapsed, lessThan(previousRoundElapsed));

      timer.pause();
      expect(timer.elapsed, lessThan(previousRoundElapsed));
    });
  });
}
