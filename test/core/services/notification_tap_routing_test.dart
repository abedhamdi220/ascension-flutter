import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/services/eye_break_notification_service.dart';
import 'package:life_game/core/services/notification_tap_event.dart';
import 'package:life_game/core/services/session_notification_payload.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.example.game/notification_tap_test');
  late EyeBreakNotificationService service;

  setUp(() {
    service = const EyeBreakNotificationService(channel: channel);
  });

  tearDown(() {
    service.setOnNotificationTap(null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('pending notification taps remain durable until acknowledged', () async {
    var acknowledged = <String>{};
    final stored = <Map<String, String>>[
      {'id': 'tap-1', 'payload': 'spend_session|spend-1'},
      {'id': 'tap-2', 'payload': 'skill_session|skill-1'},
    ];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'peekPendingNotificationTaps') {
            return stored
                .where((entry) => !acknowledged.contains(entry['id']))
                .toList();
          }
          if (call.method == 'ackNotificationTap') {
            acknowledged.add((call.arguments as Map)['id'] as String);
            return true;
          }
          return null;
        });

    final firstRead = await service.peekPendingNotificationTaps();
    expect(firstRead.map((event) => event.id), ['tap-1', 'tap-2']);
    expect(await service.acknowledgeNotificationTap('tap-1'), isTrue);
    expect(
      (await service.peekPendingNotificationTaps()).map((event) => event.id),
      ['tap-2'],
    );
  });

  test(
    'pending queue returns empty on missing plugin or platform error',
    () async {
      const missingChannel = MethodChannel('com.example.game/missing_tap_ch');
      final missingService = const EyeBreakNotificationService(
        channel: missingChannel,
      );
      expect(await missingService.peekPendingNotificationTaps(), isEmpty);
      expect(await missingService.acknowledgeNotificationTap('tap-1'), isFalse);

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            throw PlatformException(code: 'failure');
          });
      expect(await service.peekPendingNotificationTaps(), isEmpty);
      expect(await service.acknowledgeNotificationTap('tap-1'), isFalse);
    },
  );

  test('notification tap callback forwards persisted event records', () async {
    final received = <NotificationTapEvent>[];
    service.setOnNotificationTap(received.add);

    const codec = StandardMethodCodec();
    final validCalls = [
      const MethodCall('onNotificationTap', {
        'id': 'tap-1',
        'payload': 'eye_break',
      }),
      const MethodCall('onNotificationTap', {
        'id': 'tap-2',
        'payload': 'chess_session|chess-1',
      }),
      const MethodCall('onNotificationTap', {'id': '', 'payload': 'eye_break'}),
      const MethodCall('onNotificationTap', {'id': 'tap-3', 'payload': ''}),
      const MethodCall('otherMethod', {'id': 'tap-4', 'payload': 'eye_break'}),
    ];
    for (final call in validCalls) {
      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
            channel.name,
            codec.encodeMethodCall(call),
            (_) {},
          );
    }

    expect(received.map((event) => event.id), ['tap-1', 'tap-2']);
    expect(received.map((event) => event.payload), [
      'eye_break',
      'chess_session|chess-1',
    ]);
  });

  test('session notification payload requires a known type and session ID', () {
    final spend = SessionNotificationPayload.tryParse('spend_session|s-123');
    expect(spend?.type, 'spend_session');
    expect(spend?.sessionId, 's-123');

    final skill = SessionNotificationPayload.tryParse('skill_session|s-456');
    expect(skill?.type, 'skill_session');
    expect(skill?.sessionId, 's-456');

    expect(SessionNotificationPayload.tryParse('spend_session'), isNull);
    expect(SessionNotificationPayload.tryParse('spend_session|'), isNull);
    expect(SessionNotificationPayload.tryParse('skill_pause|s-1'), isNull);
    expect(SessionNotificationPayload.tryParse('unknown|s-1'), isNull);
    expect(SessionNotificationPayload.tryParse('skill_session|   '), isNull);
    final delimiterInId = SessionNotificationPayload.tryParse(
      'chess_session|session|with|delimiter',
    );
    expect(delimiterInId?.sessionId, 'session|with|delimiter');
  });
  test('session action payload preserves encoded IDs and known actions', () {
    final finish = SessionNotificationPayload.tryParse(
      'spend_session|session%7Cwith%7Cdelimiter|!action=finish',
    );
    expect(finish?.type, 'spend_session');
    expect(finish?.sessionId, 'session|with|delimiter');
    expect(finish?.action, 'finish');

    final pause = SessionNotificationPayload.tryParse(
      'skill_session|skill-9|!action=pause',
    );
    expect(pause?.sessionId, 'skill-9');
    expect(pause?.action, 'pause');

    final finishSkill = SessionNotificationPayload.tryParse(
      'skill_session|skill-9|!action=finish',
    );
    expect(finishSkill?.sessionId, 'skill-9');
    expect(finishSkill?.action, 'finish');
    expect(
      SessionNotificationPayload.tryParse(
        'skill_session|skill-9|!action=delete',
      ),
      isNull,
    );
  });
}
