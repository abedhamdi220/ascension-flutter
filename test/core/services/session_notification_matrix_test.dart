import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/services/session_notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.example.game/session_notif_matrix_test');
  late List<MethodCall> calls;
  late SessionNotificationService service;

  setUp(() {
    calls = <MethodCall>[];
    service = const SessionNotificationService(channel: channel);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return true;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('Timing & lead-window boundaries', () {
    test(
      'Spend target 5-minute heads-up boundary (299 / 300 / 301 s)',
      () async {
        // At 299s and 300s, heads-up delay <= 0 so heads-up MUST be canceled.
        for (final delay in [299, 300]) {
          calls.clear();
          expect(
            await service.scheduleSpendTarget(
              sessionId: 'spend-b',
              delaySeconds: delay,
              itemName: 'Social',
            ),
            isTrue,
          );
          final byKind = <String, String>{
            for (final c in calls)
              (c.arguments as Map)['kind'] as String: c.method,
          };
          expect(
            byKind['spend_target'],
            'scheduleSession',
            reason: 'delay=$delay',
          );
          expect(
            byKind['spend_target_heads_up'],
            'cancelSession',
            reason: 'delay=$delay',
          );
        }

        // At 301s, heads-up MUST be scheduled with delay = 1s.
        calls.clear();
        expect(
          await service.scheduleSpendTarget(
            sessionId: 'spend-b',
            delaySeconds: 301,
            itemName: 'Social',
          ),
          isTrue,
        );
        final headsUp = calls.firstWhere(
          (c) => (c.arguments as Map)['kind'] == 'spend_target_heads_up',
        );
        expect(headsUp.method, 'scheduleSession');
        expect((headsUp.arguments as Map)['delaySeconds'], 1);
      },
    );

    test('Cap 15-minute heads-up boundary (899 / 900 / 901 s)', () async {
      final lead = EconomyConfig.sessionCapHeadsUpSeconds;
      for (final delay in [lead - 1, lead]) {
        calls.clear();
        expect(
          await service.scheduleSkillCap(
            sessionId: 'skill-b',
            delaySeconds: delay,
            skillName: 'Rust',
          ),
          isTrue,
        );
        final headsUp = calls.firstWhere(
          (c) => (c.arguments as Map)['kind'] == 'skill_cap_heads_up',
        );
        expect(headsUp.method, 'cancelSession', reason: 'delay=$delay');
      }

      calls.clear();
      expect(
        await service.scheduleSkillCap(
          sessionId: 'skill-b',
          delaySeconds: lead + 1,
          skillName: 'Rust',
        ),
        isTrue,
      );
      final headsUp = calls.firstWhere(
        (c) => (c.arguments as Map)['kind'] == 'skill_cap_heads_up',
      );
      expect(headsUp.method, 'scheduleSession');
      expect((headsUp.arguments as Map)['delaySeconds'], 1);
    });

    test('target equal to or after cap cancels target & heads-up', () async {
      for (final targetDelay in [14400, 14401, 20000]) {
        calls.clear();
        expect(
          await service.scheduleSpendTarget(
            sessionId: 'spend-cap',
            delaySeconds: targetDelay,
            itemName: 'Video',
            capDelaySeconds: 14400,
          ),
          isTrue,
        );
        expect(calls.every((c) => c.method == 'cancelSession'), isTrue);
      }
    });

    test('negative, zero, and 1-second delays clamp safely', () async {
      await service.schedule(
        kind: SessionNotificationKind.chessCheckIn,
        sessionId: 'c1',
        delaySeconds: -50,
      );
      await service.schedule(
        kind: SessionNotificationKind.chessCheckIn,
        sessionId: 'c1',
        delaySeconds: 0,
      );
      await service.schedule(
        kind: SessionNotificationKind.chessCheckIn,
        sessionId: 'c1',
        delaySeconds: 1,
      );
      expect(calls.map((c) => (c.arguments as Map)['delaySeconds']), [0, 0, 1]);
    });
  });

  group('Spend completion delivery', () {
    test(
      'uses the native session-owned completion notification method',
      () async {
        expect(
          await service.notifySpendTargetReached(
            sessionId: 'spend-target-1',
            itemName: 'Reading',
          ),
          isTrue,
        );
        expect(calls, hasLength(1));
        expect(calls.single.method, 'notifySpendTargetReached');
        expect(calls.single.arguments, {
          'sessionId': 'spend-target-1',
          'itemName': 'Reading',
        });
      },
    );

    test(
      'blank session identity or activity name never reaches Android',
      () async {
        expect(
          await service.notifySpendTargetReached(
            sessionId: ' ',
            itemName: 'Reading',
          ),
          isFalse,
        );
        expect(
          await service.notifySpendTargetReached(
            sessionId: 'spend-target-1',
            itemName: ' ',
          ),
          isFalse,
        );
        expect(calls, isEmpty);
      },
    );
  });

  group('Defensive guards & reconciliation contract', () {
    test(
      'blank or whitespace sessionId returns false with zero native calls',
      () async {
        expect(
          await service.schedule(
            kind: SessionNotificationKind.spendCap,
            sessionId: '   ',
            delaySeconds: 60,
          ),
          isFalse,
        );
        expect(
          await service.cancel(SessionNotificationKind.spendCap, sessionId: ''),
          isFalse,
        );
        expect(
          await service.showPausedSession(
            kind: 'skill_live',
            sessionId: ' ',
            title: 'Paused',
            body: 'Resume',
          ),
          isFalse,
        );
        expect(
          await service.cancelLiveChronometer(
            kind: 'chess_live',
            sessionId: '',
          ),
          isFalse,
        );
        expect(calls, isEmpty);
      },
    );

    test(
      'reconcileActiveSessions preserves null for expired chess check-in',
      () async {
        final ok = await service.reconcileActiveSessions(
          chessSessionId: 'chess-99',
          chessCheckInDelaySeconds: null,
          chessCapDelaySeconds: 3600,
          chessCapHeadsUpDelaySeconds: 2700,
          chessLiveWhenWallMs: 1_700_000_000_000,
        );
        expect(ok, isTrue);
        final args = calls.single.arguments as Map;
        expect(args['chessSessionId'], 'chess-99');
        expect(args['chessCheckInDelaySeconds'], isNull);
        expect(args['chessCapDelaySeconds'], 3600);
        expect(args['chessCapHeadsUpDelaySeconds'], 2700);
      },
    );

    test(
      'setFeatureEnabled sends exact wire names and restore flags',
      () async {
        for (final feature in SessionNotificationFeature.values) {
          calls.clear();
          expect(
            await service.setFeatureEnabled(
              feature: feature,
              enabled: false,
              restore: false,
            ),
            isTrue,
          );
          expect(calls.single.method, 'setFeatureEnabled');
          expect(calls.single.arguments, {
            'feature': feature.name,
            'enabled': false,
            'restore': false,
          });
        }
      },
    );
  });
}
