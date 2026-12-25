import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/services/session_notification_payload.dart';

void main() {
  group('SessionNotificationPayload edge cases', () {
    test('parses all supported types and actions', () {
      for (final type in SessionNotificationPayload.supportedTypes) {
        final openPayload = SessionNotificationPayload.tryParse('$type|abc-1');
        expect(openPayload, isNotNull);
        expect(openPayload!.type, type);
        expect(openPayload.sessionId, 'abc-1');
        expect(openPayload.action, isNull);

        for (final action in SessionNotificationPayload.supportedActions) {
          final parsed = SessionNotificationPayload.tryParse(
            '$type|abc-1|!action=$action',
          );
          expect(parsed, isNotNull);
          expect(parsed!.type, type);
          expect(parsed.sessionId, 'abc-1');
          expect(parsed.action, action);
        }
      }
    });

    test('decodes URI-encoded sessionIds with delimiter characters', () {
      final rawId = 'sess|1/2?x=3';
      final encoded = Uri.encodeComponent(rawId);
      final parsed = SessionNotificationPayload.tryParse(
        'spend_session|$encoded|!action=pause',
      );
      expect(parsed, isNotNull);
      expect(parsed!.type, 'spend_session');
      expect(parsed.sessionId, rawId);
      expect(parsed.action, 'pause');
    });

    test(
      'rejects malformed, empty, unknown-type, or invalid-action payloads',
      () {
        const invalid = <String>[
          '',
          '   ',
          'spend_session',
          'spend_session|',
          '|session-1',
          'unknown_session|session-1',
          'eye_break',
          'spend_session|   ',
          'spend_session|s1|!action=delete',
          'spend_session|s1|!action=',
          'spend_session|%E0%A4%A|!action=pause', // invalid UTF-8 percent sequence
          'spend_session|truncated%|!action=pause', // truncated percent escape
          'spend_session|truncated%2|!action=pause', // incomplete hex escape
          'spend_session|%FF|!action=open', // invalid UTF-8 byte
          'spend_session|   |!action=finish',
        ];
        for (final payload in invalid) {
          expect(
            SessionNotificationPayload.tryParse(payload),
            isNull,
            reason: 'Expected null for payload: "$payload"',
          );
        }
      },
    );
  });
}
