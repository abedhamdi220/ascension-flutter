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
            return true;
          });

      expect(await service.ackAutomaticBreakDue(), isTrue);
      expect(await service.ackBreakDue(), isTrue);
      expect(await service.cancelAlarmOnly(), isTrue);

      expect(methods, [
        'ackAutomaticBreakDue',
        'ackBreakDue',
        'cancelAlarmOnly',
      ]);
    },
  );

  test('completed-break ACK rejects null native results', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => null);

    expect(await service.ackBreakDue(), isFalse);
  });

  test('setEnabled forwards the requested preference to Android', () async {
    MethodCall? captured;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          captured = call;
          return true;
        });

    expect(await service.setEnabled(false), isTrue);

    expect(captured?.method, 'setEnabled');
    expect(captured?.arguments, {'enabled': false});
  });
  test(
    'reports MissingPlugin separately from Android PlatformException',
    () async {
      final failures = <EyeBreakNotificationFailure>[];
      final diagnosticService = EyeBreakNotificationService(
        channel: channel,
        onFailure: failures.add,
      );

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            throw MissingPluginException('No native handler in this test.');
          });

      expect(await diagnosticService.schedule(delaySeconds: 10), isFalse);
      expect(failures, hasLength(1));
      expect(
        failures.single.kind,
        EyeBreakNotificationFailureKind.missingPlugin,
      );
      expect(failures.single.operation, 'schedule');
      expect(failures.single.code, isNull);

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            throw PlatformException(
              code: 'alarm_manager_failure',
              message: 'Unable to persist alarm.',
            );
          });

      expect(await diagnosticService.schedule(delaySeconds: 10), isFalse);
      expect(failures, hasLength(2));
      expect(
        failures.last.kind,
        EyeBreakNotificationFailureKind.platformFailure,
      );
      expect(failures.last.operation, 'schedule');
      expect(failures.last.code, 'alarm_manager_failure');
      expect(failures.last.message, 'Unable to persist alarm.');
    },
  );
}
