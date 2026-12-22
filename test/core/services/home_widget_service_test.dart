import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/services/home_widget_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.example.game/home_widget_test');
  late HomeWidgetService service;

  setUp(() {
    service = HomeWidgetService(channel: channel);
  });

  tearDown(() {
    service.dispose();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Future<void> simulateNativeAction(Object payload) async {
    final completer = Completer<void>();
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          channel.name,
          const StandardMethodCodec().encodeMethodCall(
            MethodCall('onWidgetAction', payload),
          ),
          (_) => completer.complete(),
        );
    await completer.future;
  }

  test('preserves rapid widget actions in FIFO order', () async {
    await simulateNativeAction(<String, Object>{
      'id': 'fifo_spend',
      'action': 'spend',
    });
    await simulateNativeAction(<String, Object>{
      'id': 'fifo_recover',
      'action': 'recover',
    });

    final first = service.peekPendingEntry();
    expect(first?.action, HomeWidgetAction.spend);
    expect(await service.ackAction(first!), isTrue);

    final second = service.peekPendingEntry();
    expect(second?.action, HomeWidgetAction.recover);
    expect(await service.ackAction(second!), isTrue);
    expect(service.peekPendingEntry(), isNull);
  });

  test('loadInitialAction does not overwrite a newer live action', () async {
    final initialCompleter = Completer<List<Object?>>();
    final ackedIds = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) {
          if (call.method == 'peekPendingActions') {
            return initialCompleter.future;
          }
          if (call.method == 'ackWidgetAction') {
            final args = call.arguments as Map<Object?, Object?>;
            final id = args['id'];
            if (id is String) ackedIds.add(id);
            return Future<bool>.value(true);
          }
          return Future<void>.value();
        });

    final loading = service.loadInitialAction();
    await simulateNativeAction(<String, Object>{
      'id': 'live_2',
      'action': 'recover',
    });
    initialCompleter.complete(<Object?>[
      <String, Object>{'id': 'boot_1', 'action': 'spend'},
    ]);
    await loading;

    final first = service.peekPendingEntry();
    expect(first?.action, HomeWidgetAction.spend);
    expect(first?.id, 'boot_1');
    await service.ackAction(first!);

    final second = service.peekPendingEntry();
    expect(second?.action, HomeWidgetAction.recover);
    expect(second?.id, 'live_2');
    await service.ackAction(second!);

    expect(service.peekPendingEntry(), isNull);
    expect(ackedIds, <String>['boot_1', 'live_2']);
  });

  test('acknowledges by action ID rather than object identity', () async {
    final ackedIds = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'ackWidgetAction') {
            final args = call.arguments as Map<Object?, Object?>;
            ackedIds.add(args['id'] as String);
            return true;
          }
          return null;
        });

    await simulateNativeAction(<String, Object>{
      'id': 'stable_action_1',
      'action': 'spend',
    });

    final original = service.peekPendingEntry();
    final equivalentEntry = HomeWidgetActionEntry(
      action: HomeWidgetAction.spend,
      id: original!.id,
    );
    expect(await service.ackAction(equivalentEntry), isTrue);
    expect(ackedIds, <String>['stable_action_1']);
    expect(service.peekPendingEntry(), isNull);
  });

  test('loads every initial native queue entry in FIFO order', () async {
    final ackedIds = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'peekPendingActions') {
            return <Object?>[
              <String, Object>{'id': 'boot_1', 'action': 'spend'},
              <String, Object>{'id': 'boot_2', 'action': 'recover'},
              <String, Object>{'id': 'boot_3', 'action': 'spend'},
            ];
          }
          if (call.method == 'ackWidgetAction') {
            final args = call.arguments as Map<Object?, Object?>;
            ackedIds.add(args['id'] as String);
            return true;
          }
          return null;
        });

    expect(await service.loadInitialAction(), HomeWidgetAction.spend);
    for (final expectedId in ['boot_1', 'boot_2', 'boot_3']) {
      final entry = service.peekPendingEntry();
      expect(entry?.id, expectedId);
      expect(await service.ackAction(entry!), isTrue);
    }

    expect(ackedIds, ['boot_1', 'boot_2', 'boot_3']);
    expect(service.peekPendingEntry(), isNull);
  });

  test(
    'deduplicates an initial snapshot entry already received as a live action',
    () async {
      final ackedIds = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'peekPendingActions') {
              return <Object?>[
                <String, Object>{'id': 'boot_1', 'action': 'spend'},
                <String, Object>{'id': 'boot_2', 'action': 'recover'},
                <String, Object>{'id': 'live_3', 'action': 'spend'},
              ];
            }
            if (call.method == 'ackWidgetAction') {
              final args = call.arguments as Map<Object?, Object?>;
              ackedIds.add(args['id'] as String);
              return true;
            }
            return null;
          });

      await simulateNativeAction(<String, Object>{
        'id': 'live_3',
        'action': 'spend',
      });
      await service.loadInitialAction();

      for (final expectedId in ['boot_1', 'boot_2', 'live_3']) {
        final entry = service.peekPendingEntry();
        expect(entry?.id, expectedId);
        expect(await service.ackAction(entry!), isTrue);
      }
      expect(ackedIds, ['boot_1', 'boot_2', 'live_3']);
      expect(service.peekPendingEntry(), isNull);
    },
  );

  test(
    'ignores a delayed live delivery after its native snapshot entry was ACKed',
    () async {
      final ackedIds = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'peekPendingActions') {
              return <Object?>[
                <String, Object>{'id': 'snapshot_live_race', 'action': 'spend'},
              ];
            }
            if (call.method == 'ackWidgetAction') {
              final args = call.arguments as Map<Object?, Object?>;
              ackedIds.add(args['id'] as String);
              return true;
            }
            return null;
          });

      // The durable startup snapshot can be loaded and ACKed before the live
      // MethodChannel delivery for the same tap reaches the Dart handler.
      await service.loadInitialAction();
      final entry = service.peekPendingEntry();
      expect(entry?.id, 'snapshot_live_race');
      expect(await service.ackAction(entry!), isTrue);

      await simulateNativeAction(<String, Object>{
        'id': 'snapshot_live_race',
        'action': 'spend',
      });

      expect(service.peekPendingEntry(), isNull);
      expect(ackedIds, ['snapshot_live_race']);
    },
  );

  test(
    'does not treat a null native ACK response as durable success',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'ackWidgetAction') return null;
            return null;
          });

      await simulateNativeAction(<String, Object>{
        'id': 'null_ack_1',
        'action': 'recover',
      });
      final entry = service.peekPendingEntry()!;

      expect(await service.ackAction(entry), isFalse);
      expect(service.peekPendingEntry()?.id, 'null_ack_1');
    },
  );

  test(
    'retains entry locally when native ACK throws a platform exception',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'ackWidgetAction') {
              throw PlatformException(code: 'disk_write_failed');
            }
            return null;
          });

      await simulateNativeAction(<String, Object>{
        'id': 'ack_error_1',
        'action': 'spend',
      });
      final entry = service.peekPendingEntry()!;

      expect(await service.ackAction(entry), isFalse);
      expect(service.peekPendingEntry()?.id, 'ack_error_1');
    },
  );

  test(
    'retains entry locally when native ackWidgetAction returns false',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'ackWidgetAction') return false;
            return null;
          });

      await simulateNativeAction(<String, Object>{
        'id': 'persist_1',
        'action': 'spend',
      });

      final entry = service.peekPendingEntry();
      expect(entry?.id, 'persist_1');
      final ok = await service.ackAction(entry!);
      expect(ok, isFalse);
      expect(service.peekPendingEntry()?.id, 'persist_1');
    },
  );
}
