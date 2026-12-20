import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';

void main() {
  group('ActiveSpendSession', () {
    final start = DateTime.utc(2026, 12, 12, 10);

    test('excludes Eye Break time from actual Spend duration', () {
      final session = ActiveSpendSession(
        id: 'spend-1',
        itemId: 'deep-reading',
        itemName: 'Deep Reading',
        lossPer10Min: 5,
        startedAt: start.millisecondsSinceEpoch,
        targetSeconds: 1800,
      );

      final paused = session.pauseAt(start.add(const Duration(minutes: 10)));
      expect(paused.isPaused, isTrue);
      expect(paused.accumulatedSeconds, 600);
      expect(
        paused.elapsedSeconds(start.add(const Duration(minutes: 30))),
        600,
      );

      final resumed = paused.resumeAt(start.add(const Duration(minutes: 30)));
      expect(
        resumed.elapsedSeconds(start.add(const Duration(minutes: 35))),
        900,
      );
    });

    test('paused active Spend state survives JSON round-trip', () {
      final session = ActiveSpendSession(
        id: 'spend-2',
        itemId: 'learning',
        itemName: 'Learning',
        lossPer10Min: 7,
        startedAt: start.millisecondsSinceEpoch,
        targetSeconds: 1200,
        accumulatedSeconds: 420,
        isPaused: true,
      );

      final restored = ActiveSpendSession.tryParse(
        jsonEncode(session.toJson()),
      );
      expect(restored, isNotNull);
      expect(restored!.isPaused, isTrue);
      expect(restored.accumulatedSeconds, 420);
      expect(restored.elapsedSeconds(start.add(const Duration(hours: 1))), 420);
    });

    test('rejects persisted sessions with a blank activity ID', () {
      final valid = {
        'id': 'spend-3',
        'itemId': 'learning',
        'itemName': 'Learning',
        'lossPer10Min': 7,
        'startedAt': start.millisecondsSinceEpoch,
        'targetSeconds': 600,
      };

      for (final invalidItemId in ['', '   ']) {
        expect(
          ActiveSpendSession.tryParse(
            jsonEncode({...valid, 'itemId': invalidItemId}),
          ),
          isNull,
        );
      }
    });

    test('rejects persisted sessions with a non-positive start timestamp', () {
      final valid = {
        'id': 'spend-4',
        'itemId': 'learning',
        'itemName': 'Learning',
        'lossPer10Min': 7,
        'startedAt': start.millisecondsSinceEpoch,
        'targetSeconds': 600,
      };

      for (final invalidStartedAt in [0, -1]) {
        expect(
          ActiveSpendSession.tryParse(
            jsonEncode({...valid, 'startedAt': invalidStartedAt}),
          ),
          isNull,
        );
      }
    });

    test('older persisted Spend state remains readable', () {
      final legacyJson = jsonEncode({
        'id': 'legacy',
        'itemId': 'learning',
        'itemName': 'Learning',
        'lossPer10Min': 7,
        'startedAt': start.millisecondsSinceEpoch,
        'targetSeconds': 600,
      });

      final restored = ActiveSpendSession.tryParse(legacyJson);
      expect(restored, isNotNull);
      expect(restored!.isPaused, isFalse);
      expect(restored.accumulatedSeconds, 0);
    });
  });
}
