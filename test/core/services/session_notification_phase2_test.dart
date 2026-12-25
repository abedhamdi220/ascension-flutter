import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/domain/focus_rules.dart';
import 'package:life_game/core/services/session_notification_service.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.example.game/session_notification_test');
  late List<MethodCall> calls;
  late SessionNotificationService service;

  setUp(() {
    calls = <MethodCall>[];
    service = SessionNotificationService(channel: channel);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return switch (call.method) {
            'areNotificationsEnabled' ||
            'setFeatureEnabled' ||
            'scheduleSession' ||
            'cancelSession' ||
            'cancelAllSessions' ||
            'reconcileSessions' ||
            'showPausedSession' ||
            'showLiveChronometer' ||
            'cancelLiveChronometer' ||
            'canScheduleExactAlarms' ||
            'openExactAlarmSettings' => true,
            _ => null,
          };
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test(
    'persists per-feature notification switches in native storage',
    () async {
      expect(
        await service.setFeatureEnabled(
          feature: SessionNotificationFeature.chess,
          enabled: false,
        ),
        isTrue,
      );
      expect(calls.single.method, 'setFeatureEnabled');
      expect(calls.single.arguments, {
        'feature': 'chess',
        'enabled': false,
        'restore': true,
      });

      calls.clear();
      await service.setFeatureEnabled(
        feature: SessionNotificationFeature.spend,
        enabled: true,
        restore: false,
      );
      expect(calls.single.arguments, {
        'feature': 'spend',
        'enabled': true,
        'restore': false,
      });
    },
  );

  test('SessionNotificationService schedules and cancels by kind', () async {
    expect(await service.areNotificationsEnabled(), isTrue);

    await service.scheduleSpendTarget(
      sessionId: 'spend-1',
      delaySeconds: 600,
      itemName: 'YouTube',
    );
    await service.cancelSpendTarget(sessionId: 'spend-1');
    await service.scheduleSpendCap(
      sessionId: 'spend-1',
      delaySeconds: 14400,
      itemName: 'YouTube',
    );
    await service.cancelSpendCap(sessionId: 'spend-1');
    await service.scheduleChessCheckIn(
      sessionId: 'chess-1',
      delaySeconds: 1800,
    );
    await service.cancelChessCheckIn(sessionId: 'chess-1');
    await service.scheduleChessCap(sessionId: 'chess-1', delaySeconds: 7200);
    await service.cancelChessCap(sessionId: 'chess-1');
    await service.scheduleSkillCap(
      sessionId: 'skill-1',
      delaySeconds: 14400,
      skillName: 'Dart',
    );
    await service.cancelSkillCap(sessionId: 'skill-1');
    await service.cancelAll();

    expect(calls.map((c) => c.method), [
      'areNotificationsEnabled',
      'scheduleSession', // Spend target
      'scheduleSession', // Spend target heads-up
      'cancelSession',
      'cancelSession',
      'scheduleSession', // Spend cap
      'scheduleSession', // Spend cap heads-up
      'cancelSession',
      'cancelSession',
      'scheduleSession', // Existing Chess check-in
      'cancelSession',
      'scheduleSession', // Chess cap
      'scheduleSession', // Chess cap heads-up
      'cancelSession',
      'cancelSession',
      'scheduleSession', // Skill cap
      'scheduleSession', // Skill cap heads-up
      'cancelSession',
      'cancelSession',
      'cancelAllSessions',
    ]);
    expect((calls[1].arguments as Map)['kind'], 'spend_target');
    expect((calls[1].arguments as Map)['sessionId'], 'spend-1');
    expect((calls[2].arguments as Map)['kind'], 'spend_target_heads_up');
    expect((calls[2].arguments as Map)['delaySeconds'], 300);
    expect((calls[5].arguments as Map)['kind'], 'spend_cap');
    expect((calls[6].arguments as Map)['kind'], 'spend_cap_heads_up');
    expect((calls[6].arguments as Map)['delaySeconds'], 13500);
    expect((calls[9].arguments as Map)['kind'], 'chess_check_in');
    expect((calls[11].arguments as Map)['kind'], 'chess_cap');
    expect((calls[12].arguments as Map)['kind'], 'chess_cap_heads_up');
    expect((calls[12].arguments as Map)['delaySeconds'], 6300);
    expect((calls[15].arguments as Map)['kind'], 'skill_cap');
    expect((calls[16].arguments as Map)['kind'], 'skill_cap_heads_up');
    expect((calls[16].arguments as Map)['delaySeconds'], 13500);
  });

  test(
    'skips a Spend target heads-up when the target is beyond the cap',
    () async {
      await service.scheduleSpendTarget(
        sessionId: 'spend-target-after-cap',
        delaySeconds: 5 * 60 * 60,
        capDelaySeconds: EconomyConfig.maxSpendSessionSeconds,
        itemName: 'Long activity',
      );

      final scheduledKinds = calls
          .where((call) => call.method == 'scheduleSession')
          .map((call) => (call.arguments as Map)['kind'])
          .toList();
      expect(scheduledKinds, isEmpty);
      expect(
        calls
            .where((call) => call.method == 'cancelSession')
            .map((call) => (call.arguments as Map)['kind']),
        containsAll({'spend_target', 'spend_target_heads_up'}),
      );
    },
  );

  test(
    'skips early reminders when the trigger is within the lead window',
    () async {
      await service.scheduleSpendTarget(
        sessionId: 'spend-short-target',
        delaySeconds: EconomyConfig.spendTargetHeadsUpSeconds,
        itemName: 'Short task',
      );
      await service.scheduleChessCap(
        sessionId: 'chess-near-cap',
        delaySeconds: EconomyConfig.sessionCapHeadsUpSeconds,
      );

      final schedules = calls
          .where((call) => call.method == 'scheduleSession')
          .map((call) => (call.arguments as Map)['kind'])
          .toList();
      expect(schedules, ['spend_target', 'chess_cap']);
      expect(calls.where((call) => call.method == 'cancelSession').length, 2);
    },
  );

  test(
    'reconciles native notification ownership with active sessions',
    () async {
      await service.reconcileActiveSessions(
        spendSessionId: 'spend-active',
        spendTargetSessionId: 'spend-active',
        spendTargetDelaySeconds: 120,
        spendTargetHeadsUpDelaySeconds: null,
        spendItemName: 'Video',
        spendCapDelaySeconds: 12000,
        spendCapHeadsUpDelaySeconds: 11100,
        spendLiveWhenWallMs: 1700000100000,
        spendLiveCountDown: true,
        chessSessionId: 'chess-active',
        chessCheckInDelaySeconds: 600,
        chessCapDelaySeconds: 6000,
        chessCapHeadsUpDelaySeconds: 5100,
        chessLiveWhenWallMs: 1700000000000,
        skillSessionId: 'skill-active',
        skillCapDelaySeconds: 7000,
        skillCapHeadsUpDelaySeconds: 6100,
        skillName: 'Flutter',
        skillLiveWhenWallMs: 1700000000000,
      );

      expect(calls.single.method, 'reconcileSessions');
      expect(calls.single.arguments, {
        'spendSessionId': 'spend-active',
        'spendTargetSessionId': 'spend-active',
        'spendTargetDelaySeconds': 120,
        'spendTargetHeadsUpDelaySeconds': null,
        'spendItemName': 'Video',
        'spendCapDelaySeconds': 12000,
        'spendCapHeadsUpDelaySeconds': 11100,
        'spendLiveWhenWallMs': 1700000100000,
        'spendLiveCountDown': true,
        'spendPausedSessionId': null,
        'spendResumeAsContinue': false,
        'chessSessionId': 'chess-active',
        'chessPausedSessionId': null,
        'chessCheckInDelaySeconds': 600,
        'chessCapDelaySeconds': 6000,
        'chessCapHeadsUpDelaySeconds': 5100,
        'chessLiveWhenWallMs': 1700000000000,
        'skillSessionId': 'skill-active',
        'skillPausedSessionId': null,
        'skillCapDelaySeconds': 7000,
        'skillCapHeadsUpDelaySeconds': 6100,
        'skillName': 'Flutter',
        'skillLiveWhenWallMs': 1700000000000,
      });
    },
  );

  test(
    'reconciliation can keep Spend cap while removing an acknowledged target',
    () async {
      await service.reconcileActiveSessions(
        spendSessionId: 'spend-active',
        spendTargetSessionId: null,
        spendTargetDelaySeconds: null,
        spendItemName: 'Video',
        spendCapDelaySeconds: 6000,
      );

      final arguments = calls.single.arguments as Map;
      expect(arguments['spendSessionId'], 'spend-active');
      expect(arguments['spendTargetSessionId'], isNull);
      expect(arguments['spendTargetDelaySeconds'], isNull);
      expect(arguments['spendCapDelaySeconds'], 6000);
    },
  );

  test('shows a paused session notification with its resume label', () async {
    await service.showPausedSession(
      kind: 'spend_live',
      sessionId: 'spend-paused',
      title: 'Spend paused',
      body: 'Paused',
      resumeLabel: 'Continue',
    );
    expect(calls.single.method, 'showPausedSession');
    expect(calls.single.arguments, {
      'kind': 'spend_live',
      'sessionId': 'spend-paused',
      'title': 'Spend paused',
      'body': 'Paused',
      'resumeLabel': 'Continue',
    });
  });

  test('does not create notifications without a session owner', () async {
    await service.scheduleSpendTarget(
      sessionId: ' ',
      delaySeconds: 60,
      itemName: 'Video',
    );
    await service.showChessLiveTimer(
      sessionId: '',
      startedAtWallMs: 1700000000000,
    );
    await service.cancelSkillLiveTimer(sessionId: '  ');
    expect(calls, isEmpty);
  });

  test('clamps negative delaySeconds to 0', () async {
    await service.schedule(
      kind: SessionNotificationKind.spendTarget,
      sessionId: 'spend-2',
      delaySeconds: -15,
    );
    expect((calls.single.arguments as Map)['delaySeconds'], 0);
  });

  test(
    'safe no-op when plugin is missing or throws PlatformException',
    () async {
      const missingChannel = MethodChannel(
        'com.example.game/missing_session_ch',
      );
      final missingService = const SessionNotificationService(
        channel: missingChannel,
      );
      expect(await missingService.areNotificationsEnabled(), isFalse);
      expect(
        await missingService.setFeatureEnabled(
          feature: SessionNotificationFeature.spend,
          enabled: false,
        ),
        isFalse,
      );
      await missingService.scheduleChessCheckIn(
        sessionId: 'chess-2',
        delaySeconds: 60,
      );
      await missingService.cancelChessCheckIn(sessionId: 'chess-2');
      await missingService.cancelAll();

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            throw PlatformException(code: 'unavailable');
          });
      expect(await service.areNotificationsEnabled(), isFalse);
      expect(
        await service.setFeatureEnabled(
          feature: SessionNotificationFeature.chess,
          enabled: false,
        ),
        isFalse,
      );
      await service.scheduleSpendTarget(
        sessionId: 'spend-3',
        delaySeconds: 60,
        itemName: 'Test',
      );
      await service.cancelSpendTarget(sessionId: 'spend-3');
      await service.cancelAll();
    },
  );

  test(
    'ActiveSpendSession caps elapsedSeconds and computes remainingSeconds',
    () {
      final start = DateTime.utc(2026, 1, 1, 0, 0, 0);
      final session = ActiveSpendSession(
        id: 's1',
        itemId: 'i1',
        itemName: 'Social',
        lossPer10Min: 5,
        startedAt: start.millisecondsSinceEpoch,
        targetSeconds: 600,
      );

      expect(
        session.remainingSeconds(start.add(const Duration(seconds: 200))),
        400,
      );
      expect(
        session.remainingSeconds(start.add(const Duration(seconds: 600))),
        0,
      );
      expect(session.remainingSeconds(start.add(const Duration(hours: 1))), 0);

      final tenHoursLater = start.add(const Duration(hours: 10));
      expect(
        session.elapsedSeconds(tenHoursLater),
        EconomyConfig.maxSpendSessionSeconds,
      );

      final pausedOverCap = ActiveSpendSession(
        id: 's2',
        itemId: 'i1',
        itemName: 'Social',
        lossPer10Min: 5,
        startedAt: start.millisecondsSinceEpoch,
        targetSeconds: 600,
        accumulatedSeconds: EconomyConfig.maxSpendSessionSeconds + 500,
        isPaused: true,
      );
      expect(
        pausedOverCap.elapsedSeconds(tenHoursLater),
        EconomyConfig.maxSpendSessionSeconds,
      );
    },
  );

  test(
    'ActiveChessSession caps elapsedSeconds and prevents clock-skew negatives',
    () {
      final start = DateTime.utc(2026, 1, 1, 1, 0, 0);
      final session = ActiveChessSession(
        id: 'c1',
        mode: 'play',
        url: EconomyConfig.chessPlayUrl,
        startedAt: start.millisecondsSinceEpoch,
      );

      expect(
        session.elapsedSeconds(start.subtract(const Duration(minutes: 10))),
        0,
      );

      final eightHoursLater = start.add(const Duration(hours: 8));
      final capped = session.elapsedSeconds(eightHoursLater);
      expect(capped, EconomyConfig.maxChessSessionSeconds);

      final calc = FocusRules.accumulateTimeReward(
        currentSeconds: 0,
        addedSeconds: capped,
        thresholdSeconds: EconomyConfig.chessThresholdSeconds,
        gainPerThreshold: EconomyConfig.chessAttentionGain,
      );
      // 2h cap / 10m threshold = 12 rewards max (not 48 for 8h).
      expect(calc.rewardsEarned, 12);
    },
  );

  test('ActiveChessSession pause/resume excludes paused wall time', () {
    final start = DateTime.utc(2026, 1, 1, 1, 0, 0);
    final running = ActiveChessSession(
      id: 'chess-pause-1',
      mode: 'play',
      url: EconomyConfig.chessPlayUrl,
      startedAt: start.millisecondsSinceEpoch,
    );
    final pausedAt = start.add(const Duration(minutes: 12));
    final paused = running.pauseAt(pausedAt);
    expect(paused.isPaused, isTrue);
    expect(paused.elapsedSeconds(start.add(const Duration(hours: 5))), 720);

    final resumedAt = pausedAt.add(const Duration(hours: 2));
    final resumed = paused.resumeAt(resumedAt);
    expect(resumed.isPaused, isFalse);
    expect(resumed.pausedSeconds, 7200);
    expect(
      resumed.effectiveStartWallMs,
      start.millisecondsSinceEpoch + const Duration(hours: 2).inMilliseconds,
    );
    expect(resumed.elapsedSeconds(resumedAt), 720);
    // A running chess session serializes pausedAt as null; the JSON map must
    // therefore allow nullable values without weakening the model's validation.
    expect(resumed.toJson()['pausedAt'], isNull);
    final resumedRestored = ActiveChessSession.tryParse(
      jsonEncode(resumed.toJson()),
    );
    expect(resumedRestored?.isPaused, isFalse);
    expect(resumedRestored?.pausedSeconds, 7200);

    final restored = ActiveChessSession.tryParse(jsonEncode(paused.toJson()));
    expect(restored?.id, 'chess-pause-1');
    expect(restored?.pausedAt, paused.pausedAt);
    expect(restored?.elapsedSeconds(resumedAt), 720);
  });

  test(
    'showLiveChronometer and cancelLiveChronometer send expected payloads',
    () async {
      await service.showSpendLiveTimer(
        sessionId: 'spend-live-1',
        itemName: 'Video',
        whenWallMs: 1700000600000,
        countDown: true,
      );
      await service.cancelSpendLiveTimer(sessionId: 'spend-live-1');
      await service.showChessLiveTimer(
        sessionId: 'chess-live-1',
        startedAtWallMs: 1700000000000,
      );
      await service.cancelChessLiveTimer(sessionId: 'chess-live-1');
      await service.showSkillLiveTimer(
        sessionId: 'skill-live-1',
        skillName: 'Flutter',
        effectiveStartWallMs: 1700000000000,
      );
      await service.cancelSkillLiveTimer(sessionId: 'skill-live-1');

      expect(calls.map((c) => c.method), [
        'showLiveChronometer',
        'cancelLiveChronometer',
        'showLiveChronometer',
        'cancelLiveChronometer',
        'showLiveChronometer',
        'cancelLiveChronometer',
      ]);
      final spendArgs = calls[0].arguments as Map;
      expect(spendArgs['kind'], 'spend_live');
      expect(spendArgs['sessionId'], 'spend-live-1');
      expect(spendArgs['countDown'], isTrue);
      expect(spendArgs['whenWallMs'], 1700000600000);

      final chessArgs = calls[2].arguments as Map;
      expect(chessArgs['kind'], 'chess_live');
      expect(chessArgs['countDown'], isFalse);

      final skillArgs = calls[4].arguments as Map;
      expect(skillArgs['kind'], 'skill_live');
      expect(skillArgs['countDown'], isFalse);
    },
  );
}
