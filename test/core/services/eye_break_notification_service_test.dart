import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/services/eye_break_notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.example.game/eye_break_notification_test');
  late EyeBreakNotificationService service;

  setUp(() {
    service = EyeBreakNotificationService(channel: channel);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test(
    'persists automatic and recovery markers through distinct native calls',
    () async {
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return true;
          });

      expect(await service.markBreakDue(), isTrue);
      expect(await service.markRecoveryBreakDue(), isTrue);

      expect(calls.map((call) => call.method), [
        'markBreakDue',
        'markRecoveryBreakDue',
      ]);
    },
  );

  test('treats missing or null persistence result as failure', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => null);

    expect(await service.markBreakDue(), isFalse);
    expect(await service.markRecoveryBreakDue(), isFalse);
  });

  test('returns false when Android rejects marker persistence', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => false);

    expect(await service.markBreakDue(), isFalse);
    expect(await service.markRecoveryBreakDue(), isFalse);
  });

  test('returns false when native marker persistence throws', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          throw PlatformException(code: 'storage_failure');
        });

    expect(await service.markBreakDue(), isFalse);
    expect(await service.markRecoveryBreakDue(), isFalse);
  });

  test('reads automatic and recovery markers independently', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          return switch (call.method) {
            'hasAutomaticBreakDue' => true,
            'hasRecoveryBreakDue' => false,
            'hasBreakDue' => true,
            _ => null,
          };
        });

    expect(await service.hasAutomaticBreakDue(), isTrue);
    expect(await service.hasRecoveryBreakDue(), isFalse);
    expect(await service.hasBreakDue(), isTrue);
  });

  test(
    'uses separate ACK methods for automatic and completed breaks',
    () async {
      final methods = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            methods.add(call.method);
            return call.method == 'ackBreakDue' ||
                    call.method == 'cancelAlarmOnly'
                ? null
                : true;
          });

      expect(await service.ackAutomaticBreakDue(), isTrue);
      await service.ackBreakDue();
      await service.cancelAlarmOnly();

      expect(methods, [
        'ackAutomaticBreakDue',
        'ackBreakDue',
        'cancelAlarmOnly',
      ]);
    },
  );

  test('setEnabled forwards the requested preference to Android', () async {
    MethodCall? captured;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          captured = call;
          return null;
        });

    await service.setEnabled(false);

    expect(captured?.method, 'setEnabled');
    expect(captured?.arguments, {'enabled': false});
  });
}
