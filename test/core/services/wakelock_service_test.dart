import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/services/wakelock_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'nested owners keep wakelock enabled until the final owner releases',
    () async {
      var enableCalls = 0;
      var disableCalls = 0;
      final service = WakelockService(
        enable: () async {
          enableCalls++;
        },
        disable: () async {
          disableCalls++;
        },
      );
      final skillSession = Object();
      final eyeBreakOverlay = Object();

      await service.setOwnerEnabled(skillSession, enabled: true);
      await service.setOwnerEnabled(eyeBreakOverlay, enabled: true);

      expect(service.activeOwnerCount, 2);
      expect(service.platformEnabled, isTrue);
      expect(enableCalls, 1);
      expect(disableCalls, 0);

      await service.setOwnerEnabled(eyeBreakOverlay, enabled: false);

      expect(service.activeOwnerCount, 1);
      expect(service.platformEnabled, isTrue);
      expect(disableCalls, 0);

      await service.setOwnerEnabled(skillSession, enabled: false);

      expect(service.activeOwnerCount, 0);
      expect(service.platformEnabled, isFalse);
      expect(disableCalls, 1);
    },
  );

  test('duplicate acquire/release and unknown owners are idempotent', () async {
    var enableCalls = 0;
    var disableCalls = 0;
    final service = WakelockService(
      enable: () async {
        enableCalls++;
      },
      disable: () async {
        disableCalls++;
      },
    );
    final owner = Object();
    final unknownOwner = Object();

    await service.setOwnerEnabled(owner, enabled: true);
    await service.setOwnerEnabled(owner, enabled: true);
    await service.setOwnerEnabled(unknownOwner, enabled: false);

    expect(service.activeOwnerCount, 1);
    expect(enableCalls, 1);
    expect(disableCalls, 0);

    await service.setOwnerEnabled(owner, enabled: false);
    await service.setOwnerEnabled(owner, enabled: false);

    expect(service.activeOwnerCount, 0);
    expect(disableCalls, 1);
  });

  test(
    'serializes a release requested while platform enable is in flight',
    () async {
      final enableGate = Completer<void>();
      final events = <String>[];
      final service = WakelockService(
        enable: () async {
          events.add('enable-start');
          await enableGate.future;
          events.add('enable-finish');
        },
        disable: () async {
          events.add('disable');
        },
      );
      final owner = Object();

      final acquire = service.setOwnerEnabled(owner, enabled: true);
      final release = service.setOwnerEnabled(owner, enabled: false);

      await Future<void>.delayed(Duration.zero);
      expect(events, ['enable-start']);
      enableGate.complete();
      await Future.wait([acquire, release]);

      expect(events, ['enable-start', 'enable-finish', 'disable']);
      expect(service.activeOwnerCount, 0);
      expect(service.platformEnabled, isFalse);
    },
  );

  test(
    'a failed enable does not poison the queue and a later request retries',
    () async {
      var enableCalls = 0;
      var disableCalls = 0;
      final service = WakelockService(
        enable: () async {
          enableCalls++;
          if (enableCalls == 1) {
            throw StateError('simulated platform failure');
          }
        },
        disable: () async {
          disableCalls++;
        },
      );
      final owner = Object();

      await service.setOwnerEnabled(owner, enabled: true);
      expect(service.activeOwnerCount, 1);
      expect(service.platformEnabled, isNull);

      await service.setOwnerEnabled(owner, enabled: true);
      expect(enableCalls, 2);
      expect(service.platformEnabled, isTrue);

      await service.setOwnerEnabled(owner, enabled: false);
      expect(disableCalls, 1);
      expect(service.platformEnabled, isFalse);
    },
  );
}
