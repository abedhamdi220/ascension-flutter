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
      expect(restored.targetReachedAcknowledged, isFalse);
    });

    test(
      'preserves targetReached pause reason and computes remainingSeconds',
      () {
        final session = ActiveSpendSession(
          id: 'spend-target',
          itemId: 'reading',
          itemName: 'Reading',
          lossPer10Min: 5,
          startedAt: start.millisecondsSinceEpoch,
          targetSeconds: 600,
        );

        expect(
          session.remainingSeconds(start.add(const Duration(seconds: 250))),
          350,
        );
        expect(
          session.remainingSeconds(start.add(const Duration(seconds: 900))),
          0,
        );

        final paused = session.pauseAt(
          start.add(const Duration(seconds: 600)),
          reason: SpendPauseReason.targetReached,
        );
        final restored = ActiveSpendSession.tryParse(
          jsonEncode(paused.toJson()),
        );
        expect(restored, isNotNull);
        expect(restored!.pauseReason, SpendPauseReason.targetReached);
        expect(restored.isPaused, isTrue);
        expect(restored.accumulatedSeconds, 600);

        final resumed = restored.resumeAt(
          start.add(const Duration(seconds: 700)),
        );
        expect(resumed.pauseReason, isNull);
        expect(resumed.isPaused, isFalse);
      },
    );

    test('target reached resume decision survives JSON round-trip', () {
      final session = ActiveSpendSession(
        id: 'spend-target-resume',
        itemId: 'reading',
        itemName: 'Reading',
        lossPer10Min: 5,
        startedAt: start.millisecondsSinceEpoch,
        targetSeconds: 600,
      );

      final targetPaused = session.pauseAt(
        start.add(const Duration(seconds: 600)),
        reason: SpendPauseReason.targetReached,
      );
      final resumed = targetPaused.resumeAt(
        start.add(const Duration(seconds: 620)),
      );
      expect(resumed.targetReachedAcknowledged, isTrue);

      final restored = ActiveSpendSession.tryParse(
        jsonEncode(resumed.toJson()),
      );
      expect(restored, isNotNull);
      expect(restored!.targetReachedAcknowledged, isTrue);
      expect(restored.isPaused, isFalse);
    });

    test('target decision remains acknowledged across later Eye Break pause and resume', () {
      final initial = ActiveSpendSession(
        id: 'spend-target-then-eye-break',
        itemId: 'reading',
        itemName: 'Reading',
        lossPer10Min: 5,
        startedAt: start.millisecondsSinceEpoch,
        targetSeconds: 600,
      );

      final targetPaused = initial.pauseAt(
        start.add(const Duration(seconds: 600)),
        reason: SpendPauseReason.targetReached,
      );
      final continued = targetPaused.resumeAt(
        start.add(const Duration(seconds: 620)),
      );
      final eyeBreakPaused = continued.pauseAt(
        start.add(const Duration(seconds: 900)),
        reason: SpendPauseReason.eyeBreak,
      );
      final persisted = ActiveSpendSession.tryParse(
        jsonEncode(eyeBreakPaused.toJson()),
      );

      expect(persisted, isNotNull);
      expect(persisted!.pauseReason, SpendPauseReason.eyeBreak);
      expect(persisted.targetReachedAcknowledged, isTrue);

      final resumed = persisted.resumeAt(
        start.add(const Duration(minutes: 20)),
      );
      expect(resumed.isPaused, isFalse);
      expect(resumed.pauseReason, isNull);
      expect(resumed.targetReachedAcknowledged, isTrue);
    });

    test('rejects a non-boolean persisted target decision', () {
      final invalidJson = jsonEncode({
        'id': 'invalid-target-ack',
        'itemId': 'reading',
        'itemName': 'Reading',
        'lossPer10Min': 5,
        'startedAt': start.millisecondsSinceEpoch,
        'targetSeconds': 600,
        'targetReachedAcknowledged': 'true',
      });

      expect(ActiveSpendSession.tryParse(invalidJson), isNull);
    });

    test(
      'legacy session without target decision defaults to unacknowledged',
      () {
        final legacyJson = jsonEncode({
          'id': 'legacy-target-ack',
          'itemId': 'reading',
          'itemName': 'Reading',
          'lossPer10Min': 5,
          'startedAt': start.millisecondsSinceEpoch,
          'targetSeconds': 600,
          'isPaused': false,
        });

        final restored = ActiveSpendSession.tryParse(legacyJson);
        expect(restored, isNotNull);
        expect(restored!.targetReachedAcknowledged, isFalse);
      },
    );

    test('legacy paused Spend state defaults pauseReason to eyeBreak', () {
      final legacyPausedJson = jsonEncode({
        'id': 'legacy-paused',
        'itemId': 'learning',
        'itemName': 'Learning',
        'lossPer10Min': 7,
        'startedAt': start.millisecondsSinceEpoch,
        'targetSeconds': 600,
        'accumulatedSeconds': 120,
        'isPaused': true,
      });

      final restored = ActiveSpendSession.tryParse(legacyPausedJson);
      expect(restored, isNotNull);
      expect(restored!.isPaused, isTrue);
      expect(restored.pauseReason, SpendPauseReason.eyeBreak);
    });
  });
}
