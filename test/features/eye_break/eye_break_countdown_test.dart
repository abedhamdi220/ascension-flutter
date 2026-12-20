import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/features/eye_break/presentation/timing/eye_break_countdown.dart';

void main() {
  group('EyeBreakCountdown', () {
    test('does not count time while the app is in the background', () {
      var monotonicNow = Duration.zero;
      final countdown = EyeBreakCountdown(monotonicNow: () => monotonicNow);
      addTearDown(countdown.dispose);

      countdown.resume();
      monotonicNow = const Duration(seconds: 10);
      expect(countdown.elapsed, const Duration(seconds: 10));

      countdown.pause();
      monotonicNow += const Duration(hours: 2);
      expect(countdown.elapsed, const Duration(seconds: 10));
      expect(countdown.isRunning, isFalse);

      countdown.resume();
      monotonicNow += const Duration(seconds: 20);
      expect(countdown.elapsed, const Duration(seconds: 30));
    });

    test('multiple foreground interruptions exclude every background gap', () {
      var monotonicNow = Duration.zero;
      final countdown = EyeBreakCountdown(monotonicNow: () => monotonicNow);
      addTearDown(countdown.dispose);

      countdown.resume();
      monotonicNow += const Duration(seconds: 7);
      countdown.pause();

      monotonicNow += const Duration(hours: 1);
      countdown.resume();
      monotonicNow += const Duration(seconds: 8);
      countdown.pause();

      monotonicNow += const Duration(hours: 2);
      countdown.resume();
      monotonicNow += const Duration(seconds: 15);

      expect(countdown.elapsed, const Duration(seconds: 30));
      expect(countdown.isRunning, isTrue);

      countdown.pause();
      monotonicNow += const Duration(days: 1);
      expect(countdown.elapsed, const Duration(seconds: 30));
      expect(countdown.isRunning, isFalse);
    });

    test('repeated resume and pause calls do not double-count time', () {
      var monotonicNow = Duration.zero;
      final countdown = EyeBreakCountdown(monotonicNow: () => monotonicNow);
      addTearDown(countdown.dispose);

      countdown.resume();
      countdown.resume();
      monotonicNow = const Duration(seconds: 5);
      countdown.pause();
      countdown.pause();
      monotonicNow += const Duration(seconds: 10);
      countdown.resume();
      countdown.resume();
      monotonicNow += const Duration(seconds: 5);

      expect(countdown.elapsed, const Duration(seconds: 10));
    });

    test('retains the final elapsed value after disposal', () {
      var monotonicNow = Duration.zero;
      final countdown = EyeBreakCountdown(monotonicNow: () => monotonicNow);

      countdown.resume();
      monotonicNow = const Duration(seconds: 12);
      countdown.dispose();
      monotonicNow += const Duration(minutes: 1);

      expect(countdown.elapsed, const Duration(seconds: 12));
      expect(countdown.isRunning, isFalse);
    });
  });
}
