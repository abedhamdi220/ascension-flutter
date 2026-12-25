import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/services/eye_break_notification_service.dart';
import 'package:life_game/core/services/session_notification_service.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SessionNotificationService truthful bool contract', () {
    const channel = MethodChannel(
      'com.example.game/session_notif_contract_test',
    );
    late SessionNotificationService service;
    Object? nextResponse;
    bool throwPlatformError = false;
    bool throwMissingPlugin = false;

    setUp(() {
      nextResponse = true;
      throwPlatformError = false;
      throwMissingPlugin = false;
      service = const SessionNotificationService(channel: channel);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (throwMissingPlugin) {
              throw MissingPluginException('missing');
            }
            if (throwPlatformError) {
              throw PlatformException(
                code: 'STORAGE_FAILED',
                message: 'disk full',
              );
            }
            return nextResponse;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('returns true only when native layer confirms success', () async {
      nextResponse = true;
      expect(
        await service.schedule(
          kind: SessionNotificationKind.chessCheckIn,
          sessionId: 'chess-1',
          delaySeconds: 1800,
        ),
        isTrue,
      );
      expect(
        await service.cancel(
          SessionNotificationKind.chessCheckIn,
          sessionId: 'chess-1',
        ),
        isTrue,
      );
      expect(await service.cancelAll(), isTrue);
      expect(await service.canScheduleExactAlarms(), isTrue);
      expect(await service.openExactAlarmSettings(), isTrue);
      expect(await service.reconcileActiveSessions(), isTrue);
    });

    test('returns false on null, false, PlatformException, or MissingPluginException', () async {
      nextResponse = null;
      expect(
        await service.schedule(
          kind: SessionNotificationKind.spendTarget,
          sessionId: 'spend-1',
          delaySeconds: 600,
        ),
        isFalse,
      );

      nextResponse = false;
      expect(
        await service.cancel(
          SessionNotificationKind.spendTarget,
          sessionId: 'spend-1',
        ),
        isFalse,
      );

      throwPlatformError = true;
      expect(await service.cancelAll(), isFalse);
      expect(await service.reconcileActiveSessions(), isFalse);
      expect(await service.canScheduleExactAlarms(), isFalse);
      expect(await service.openExactAlarmSettings(), isFalse);

      throwPlatformError = false;
      throwMissingPlugin = true;
      expect(
        await service.showPausedSession(
          kind: 'skill_live',
          sessionId: 'skill-1',
          title: 'Paused',
          body: 'Resume',
        ),
        isFalse,
      );
      expect(
        await service.cancelLiveChronometer(
          kind: 'skill_live',
          sessionId: 'skill-1',
        ),
        isFalse,
      );
    });
  });

  group('EyeBreakNotificationService truthful bool contract', () {
    const channel = MethodChannel('com.example.game/eye_break_contract_test');
    late EyeBreakNotificationService service;
    Object? nextResponse;
    bool throwPlatformError = false;

    setUp(() {
      nextResponse = true;
      throwPlatformError = false;
      service = const EyeBreakNotificationService(channel: channel);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (throwPlatformError) {
              throw PlatformException(code: 'ALARM_ERROR', message: 'failed');
            }
            return nextResponse;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('propagates true and false faithfully', () async {
      nextResponse = true;
      expect(await service.schedule(delaySeconds: 1200), isTrue);
      expect(await service.setEnabled(false), isTrue);
      expect(await service.cancelAlarmOnly(), isTrue);
      expect(await service.cancelNotification(), isTrue);
      expect(await service.ackBreakDue(), isTrue);
      expect(await service.cancel(), isTrue);
      expect(await service.showNow(isRecovery: true), isTrue);

      nextResponse = false;
      expect(await service.schedule(delaySeconds: 1200), isFalse);
      expect(await service.ackBreakDue(), isFalse);
      expect(await service.cancel(), isFalse);

      nextResponse = null;
      expect(await service.showNow(), isFalse);
      expect(await service.ackBreakDue(), isFalse);

      throwPlatformError = true;
      expect(await service.schedule(delaySeconds: 60), isFalse);
      expect(await service.ackBreakDue(), isFalse);
      expect(await service.cancelAlarmOnly(), isFalse);
      expect(await service.setEnabled(true), isFalse);
    });
  });

  group('ChessCompletionReceipt durability model', () {
    test('round-trips JSON and tracks multi-stage completion flags', () {
      const initial = ChessCompletionReceipt(
        sessionId: 'chess-42',
        displayLabel: 'Chess play (Chess.com)',
        elapsedSeconds: 300,
        rewardsEarned: 1,
        attentionGain: 10.0,
        remainingSeconds: 200,
        attentionBefore: 50.0,
      );

      final parsed = ChessCompletionReceipt.tryParse(
        jsonEncode(initial.toJson()),
      );
      expect(parsed, isNotNull);
      expect(parsed!.sessionId, 'chess-42');
      expect(parsed.elapsedSeconds, 300);
      expect(parsed.rewardsEarned, 1);
      expect(parsed.attentionGain, 10.0);
      expect(parsed.remainingSeconds, 200);
      expect(parsed.rewardApplied, isFalse);
      expect(parsed.accumulatorSaved, isFalse);
      expect(parsed.sessionCleared, isFalse);

      final afterReward = parsed.copyWith(
        rewardApplied: true,
        attentionAfter: 60.0,
      );
      final afterAccum = afterReward.copyWith(accumulatorSaved: true);
      final afterClear = afterAccum.copyWith(sessionCleared: true);

      final reloaded = ChessCompletionReceipt.tryParse(
        jsonEncode(afterClear.toJson()),
      );
      expect(reloaded, isNotNull);
      expect(reloaded!.rewardApplied, isTrue);
      expect(reloaded.attentionAfter, 60.0);
      expect(reloaded.accumulatorSaved, isTrue);
      expect(reloaded.sessionCleared, isTrue);
      // Frozen remainingSeconds stays 200 even after accumulator save.
      expect(reloaded.remainingSeconds, 200);
    });

    test('rejects malformed or incomplete JSON payloads', () {
      expect(ChessCompletionReceipt.tryParse(null), isNull);
      expect(ChessCompletionReceipt.tryParse(''), isNull);
      expect(ChessCompletionReceipt.tryParse('not json'), isNull);
      expect(ChessCompletionReceipt.tryParse('{}'), isNull);
      expect(
        ChessCompletionReceipt.tryParse(
          jsonEncode({
            'sessionId': '',
            'displayLabel': 'Chess',
            'elapsedSeconds': 300,
            'rewardsEarned': 1,
            'attentionGain': 10,
            'remainingSeconds': 200,
            'attentionBefore': 50,
          }),
        ),
        isNull,
      );
    });
  });
}
