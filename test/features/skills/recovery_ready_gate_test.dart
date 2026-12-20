import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/features/skills/presentation/widgets/recovery_ready_gate.dart';

void main() {
  group('RecoveryReadyGate', () {
    test('allows retry when the continuation callback fails', () async {
      final gate = RecoveryReadyGate();
      var attempts = 0;

      Future<void> callback() async {
        attempts++;
        if (attempts == 1) throw StateError('temporary navigation failure');
      }

      await expectLater(gate.notify(callback), throwsStateError);
      expect(gate.isCompleted, isFalse);

      await gate.notify(callback);
      expect(gate.isCompleted, isTrue);
      expect(attempts, 2);

      await gate.notify(callback);
      expect(attempts, 2);
    });

    test('completes when no continuation callback is registered', () async {
      final gate = RecoveryReadyGate();

      await gate.notify(null);

      expect(gate.isCompleted, isTrue);
    });
  });
}
