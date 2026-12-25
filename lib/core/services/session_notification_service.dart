import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:life_game/core/constants/economy_config.dart';

enum SessionNotificationFeature { spend, chess, skill }

extension on SessionNotificationFeature {
  String get wireName => switch (this) {
    SessionNotificationFeature.spend => 'spend',
    SessionNotificationFeature.chess => 'chess',
    SessionNotificationFeature.skill => 'skill',
  };
}

enum SessionNotificationKind {
  spendTarget,
  spendCap,
  chessCheckIn,
  chessCap,
  skillCap,
  spendTargetHeadsUp,
  spendCapHeadsUp,
  chessCapHeadsUp,
  skillCapHeadsUp,
}

extension on SessionNotificationKind {
  String get wireName => switch (this) {
    SessionNotificationKind.spendTarget => 'spend_target',
    SessionNotificationKind.spendCap => 'spend_cap',
    SessionNotificationKind.chessCheckIn => 'chess_check_in',
    SessionNotificationKind.chessCap => 'chess_cap',
    SessionNotificationKind.skillCap => 'skill_cap',
    SessionNotificationKind.spendTargetHeadsUp => 'spend_target_heads_up',
    SessionNotificationKind.spendCapHeadsUp => 'spend_cap_heads_up',
    SessionNotificationKind.chessCapHeadsUp => 'chess_cap_heads_up',
    SessionNotificationKind.skillCapHeadsUp => 'skill_cap_heads_up',
  };
}

/// Typed MethodChannel bridge for native notifications owned by a session.
/// Every scheduled/live notification is tied to a durable session ID so a
/// stale alarm cannot navigate to or cancel a replacement session.
class SessionNotificationService {
  const SessionNotificationService({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(_channelName);

  static const String _channelName = 'com.example.game/session_notification';

  final MethodChannel _channel;

  Future<bool> areNotificationsEnabled() async {
    try {
      final enabled = await _channel.invokeMethod<bool>(
        'areNotificationsEnabled',
      );
      return enabled ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> schedule({
    required SessionNotificationKind kind,
    required String sessionId,
    required int delaySeconds,
    String? title,
    String? body,
  }) async {
    if (sessionId.trim().isEmpty) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'scheduleSession',
        <String, Object>{
          'kind': kind.wireName,
          'sessionId': sessionId,
          'delaySeconds': delaySeconds < 0 ? 0 : delaySeconds,
          if (title != null && title.isNotEmpty) 'title': title,
          if (body != null && body.isNotEmpty) 'body': body,
        },
      );
      return ok ?? false;
    } on MissingPluginException {
      // Safe no-op outside Android runtime.
      return false;
    } on PlatformException catch (error) {
      debugPrint('SessionNotificationService.schedule failed: $error');
      return false;
    }
  }

  Future<bool> cancel(
    SessionNotificationKind kind, {
    required String sessionId,
  }) async {
    if (sessionId.trim().isEmpty) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'cancelSession',
        <String, Object>{'kind': kind.wireName, 'sessionId': sessionId},
      );
      return ok ?? false;
    } on MissingPluginException {
      // Safe no-op outside Android runtime.
      return false;
    } on PlatformException catch (error) {
      debugPrint('SessionNotificationService.cancel failed: $error');
      return false;
    }
  }

  Future<bool> cancelAll() async {
    try {
      final ok = await _channel.invokeMethod<bool>('cancelAllSessions');
      return ok ?? false;
    } on MissingPluginException {
      // Safe no-op outside Android runtime.
      return false;
    } on PlatformException catch (error) {
      debugPrint('SessionNotificationService.cancelAll failed: $error');
      return false;
    }
  }

  Future<bool> canScheduleExactAlarms() async {
    try {
      final allowed = await _channel.invokeMethod<bool>(
        'canScheduleExactAlarms',
      );
      return allowed ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (error) {
      debugPrint(
        'SessionNotificationService.canScheduleExactAlarms failed: $error',
      );
      return false;
    }
  }

  Future<bool> openExactAlarmSettings() async {
    try {
      final opened = await _channel.invokeMethod<bool>(
        'openExactAlarmSettings',
      );
      return opened ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (error) {
      debugPrint(
        'SessionNotificationService.openExactAlarmSettings failed: $error',
      );
      return false;
    }
  }

  /// Persists a per-feature notification preference in Android's native
  /// store so alarms and boot receivers respect it while Flutter is stopped.
  /// When [restore] is false, enabling only updates the preference; the next
  /// authoritative session reconciliation rebuilds notifications.
  Future<bool> setFeatureEnabled({
    required SessionNotificationFeature feature,
    required bool enabled,
    bool restore = true,
  }) async {
    try {
      final saved = await _channel.invokeMethod<bool>(
        'setFeatureEnabled',
        <String, Object>{
          'feature': feature.wireName,
          'enabled': enabled,
          'restore': restore,
        },
      );
      return saved ?? false;
    } on MissingPluginException {
      // Safe no-op outside Android runtime.
      return false;
    } on PlatformException catch (error) {
      debugPrint('SessionNotificationService.setFeatureEnabled failed: $error');
      return false;
    }
  }

  Future<bool> _scheduleEarlyReminder({
    required SessionNotificationKind kind,
    required String sessionId,
    required int triggerDelaySeconds,
    required int leadSeconds,
    required String title,
    required String body,
  }) async {
    if (sessionId.trim().isEmpty) return false;
    final reminderDelay = triggerDelaySeconds - leadSeconds;
    if (reminderDelay <= 0) {
      return cancel(kind, sessionId: sessionId);
    }
    return schedule(
      kind: kind,
      sessionId: sessionId,
      delaySeconds: reminderDelay,
      title: title,
      body: body,
    );
  }

  Future<bool> scheduleSpendTarget({
    required String sessionId,
    required int delaySeconds,
    required String itemName,
    int? capDelaySeconds,
  }) async {
    if (sessionId.trim().isEmpty) return false;
    final targetPrecedesCap =
        delaySeconds <
        (capDelaySeconds ?? EconomyConfig.maxSpendSessionSeconds);
    final results = await Future.wait<bool>([
      if (targetPrecedesCap)
        schedule(
          kind: SessionNotificationKind.spendTarget,
          sessionId: sessionId,
          delaySeconds: delaySeconds,
          title: 'Spend target reached',
          body: '$itemName reached its target. Return to finish or continue.',
        )
      else
        cancel(SessionNotificationKind.spendTarget, sessionId: sessionId),
      if (targetPrecedesCap)
        _scheduleEarlyReminder(
          kind: SessionNotificationKind.spendTargetHeadsUp,
          sessionId: sessionId,
          triggerDelaySeconds: delaySeconds,
          leadSeconds: EconomyConfig.spendTargetHeadsUpSeconds,
          title: 'Spend target approaching',
          body: '$itemName is 5 minutes away from its target.',
        )
      else
        cancel(
          SessionNotificationKind.spendTargetHeadsUp,
          sessionId: sessionId,
        ),
    ]);
    return results.every((ok) => ok);
  }

  /// Delivers the Spend target-completion alert immediately after Flutter has
  /// durably paused the owning session. Android deduplicates this against the
  /// scheduled AlarmManager delivery using the session ID, so the foreground
  /// timer and the native alarm cannot produce two completion alerts.
  Future<bool> notifySpendTargetReached({
    required String sessionId,
    required String itemName,
  }) async {
    if (sessionId.trim().isEmpty || itemName.trim().isEmpty) return false;
    try {
      final delivered = await _channel.invokeMethod<bool>(
        'notifySpendTargetReached',
        <String, Object>{'sessionId': sessionId, 'itemName': itemName},
      );
      return delivered ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (error) {
      debugPrint(
        'SessionNotificationService.notifySpendTargetReached failed: $error',
      );
      return false;
    }
  }

  Future<bool> cancelSpendTarget({required String sessionId}) async {
    final results = await Future.wait<bool>([
      cancel(SessionNotificationKind.spendTarget, sessionId: sessionId),
      cancel(SessionNotificationKind.spendTargetHeadsUp, sessionId: sessionId),
    ]);
    return results.every((ok) => ok);
  }

  Future<bool> scheduleSpendCap({
    required String sessionId,
    required int delaySeconds,
    required String itemName,
  }) async {
    if (sessionId.trim().isEmpty) return false;
    final results = await Future.wait<bool>([
      schedule(
        kind: SessionNotificationKind.spendCap,
        sessionId: sessionId,
        delaySeconds: delaySeconds,
        title: 'Spend session limit reached',
        body:
            'The 4-hour limit for $itemName was reached. Additional time is not counted.',
      ),
      _scheduleEarlyReminder(
        kind: SessionNotificationKind.spendCapHeadsUp,
        sessionId: sessionId,
        triggerDelaySeconds: delaySeconds,
        leadSeconds: EconomyConfig.sessionCapHeadsUpSeconds,
        title: 'Spend limit approaching',
        body: '$itemName will reach its 4-hour limit in 15 minutes.',
      ),
    ]);
    return results.every((ok) => ok);
  }

  Future<bool> cancelSpendCap({required String sessionId}) async {
    final results = await Future.wait<bool>([
      cancel(SessionNotificationKind.spendCap, sessionId: sessionId),
      cancel(SessionNotificationKind.spendCapHeadsUp, sessionId: sessionId),
    ]);
    return results.every((ok) => ok);
  }

  Future<bool> scheduleChessCheckIn({
    required String sessionId,
    required int delaySeconds,
  }) => schedule(
    kind: SessionNotificationKind.chessCheckIn,
    sessionId: sessionId,
    delaySeconds: delaySeconds,
    title: 'Still playing chess?',
    body: 'Return to Ascension to finish your chess session.',
  );

  Future<bool> cancelChessCheckIn({required String sessionId}) =>
      cancel(SessionNotificationKind.chessCheckIn, sessionId: sessionId);

  Future<bool> scheduleChessCap({
    required String sessionId,
    required int delaySeconds,
  }) async {
    if (sessionId.trim().isEmpty) return false;
    final results = await Future.wait<bool>([
      schedule(
        kind: SessionNotificationKind.chessCap,
        sessionId: sessionId,
        delaySeconds: delaySeconds,
        title: 'Chess session cap reached',
        body: 'Your 2-hour chess cap was reached. Return to save your reward.',
      ),
      _scheduleEarlyReminder(
        kind: SessionNotificationKind.chessCapHeadsUp,
        sessionId: sessionId,
        triggerDelaySeconds: delaySeconds,
        leadSeconds: EconomyConfig.sessionCapHeadsUpSeconds,
        title: 'Chess time limit approaching',
        body: 'Your 2-hour chess limit is 15 minutes away.',
      ),
    ]);
    return results.every((ok) => ok);
  }

  Future<bool> cancelChessCap({required String sessionId}) async {
    final results = await Future.wait<bool>([
      cancel(SessionNotificationKind.chessCap, sessionId: sessionId),
      cancel(SessionNotificationKind.chessCapHeadsUp, sessionId: sessionId),
    ]);
    return results.every((ok) => ok);
  }

  Future<bool> scheduleSkillCap({
    required String sessionId,
    required int delaySeconds,
    required String skillName,
  }) async {
    if (sessionId.trim().isEmpty) return false;
    final results = await Future.wait<bool>([
      schedule(
        kind: SessionNotificationKind.skillCap,
        sessionId: sessionId,
        delaySeconds: delaySeconds,
        title: 'Session cap reached',
        body:
            '$skillName reached the 4-hour limit. Additional time is not counted.',
      ),
      _scheduleEarlyReminder(
        kind: SessionNotificationKind.skillCapHeadsUp,
        sessionId: sessionId,
        triggerDelaySeconds: delaySeconds,
        leadSeconds: EconomyConfig.sessionCapHeadsUpSeconds,
        title: 'Practice time limit approaching',
        body: '$skillName will reach the 4-hour limit in 15 minutes.',
      ),
    ]);
    return results.every((ok) => ok);
  }

  Future<bool> cancelSkillCap({required String sessionId}) async {
    final results = await Future.wait<bool>([
      cancel(SessionNotificationKind.skillCap, sessionId: sessionId),
      cancel(SessionNotificationKind.skillCapHeadsUp, sessionId: sessionId),
    ]);
    return results.every((ok) => ok);
  }

  Future<bool> showLiveChronometer({
    required String kind,
    required String sessionId,
    required String title,
    required String body,
    required int whenWallMs,
    required bool countDown,
  }) async {
    if (sessionId.trim().isEmpty) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'showLiveChronometer',
        <String, Object>{
          'kind': kind,
          'sessionId': sessionId,
          'title': title,
          'body': body,
          'whenWallMs': whenWallMs,
          'countDown': countDown,
        },
      );
      return ok ?? false;
    } on MissingPluginException {
      // Safe no-op outside Android runtime.
      return false;
    } on PlatformException catch (error) {
      debugPrint(
        'SessionNotificationService.showLiveChronometer failed: $error',
      );
      return false;
    }
  }

  /// Shows a resumable paused-session notification using the same stable
  /// native notification ID as the live chronometer.
  Future<bool> showPausedSession({
    required String kind,
    required String sessionId,
    required String title,
    required String body,
    String resumeLabel = 'Resume',
  }) async {
    if (sessionId.trim().isEmpty) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'showPausedSession',
        <String, Object>{
          'kind': kind,
          'sessionId': sessionId,
          'title': title,
          'body': body,
          'resumeLabel': resumeLabel,
        },
      );
      return ok ?? false;
    } on MissingPluginException {
      // Safe no-op outside Android runtime.
      return false;
    } on PlatformException catch (error) {
      debugPrint('SessionNotificationService.showPausedSession failed: $error');
      return false;
    }
  }

  Future<bool> cancelLiveChronometer({
    required String kind,
    required String sessionId,
  }) async {
    if (sessionId.trim().isEmpty) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'cancelLiveChronometer',
        <String, Object>{'kind': kind, 'sessionId': sessionId},
      );
      return ok ?? false;
    } on MissingPluginException {
      // Safe no-op outside Android runtime.
      return false;
    } on PlatformException catch (error) {
      debugPrint(
        'SessionNotificationService.cancelLiveChronometer failed: $error',
      );
      return false;
    }
  }

  Future<bool> showSpendLiveTimer({
    required String sessionId,
    required String itemName,
    required int whenWallMs,
    required bool countDown,
  }) => showLiveChronometer(
    kind: 'spend_live',
    sessionId: sessionId,
    title: 'Spend: $itemName',
    body: countDown ? 'Time remaining until target' : 'Active Spend duration',
    whenWallMs: whenWallMs,
    countDown: countDown,
  );

  Future<bool> cancelSpendLiveTimer({required String sessionId}) =>
      cancelLiveChronometer(kind: 'spend_live', sessionId: sessionId);

  Future<bool> showChessLiveTimer({
    required String sessionId,
    required int startedAtWallMs,
  }) => showLiveChronometer(
    kind: 'chess_live',
    sessionId: sessionId,
    title: 'Chess session active',
    body: 'Tap to return to your session',
    whenWallMs: startedAtWallMs,
    countDown: false,
  );

  Future<bool> cancelChessLiveTimer({required String sessionId}) =>
      cancelLiveChronometer(kind: 'chess_live', sessionId: sessionId);

  Future<bool> showSkillLiveTimer({
    required String sessionId,
    required String skillName,
    required int effectiveStartWallMs,
  }) => showLiveChronometer(
    kind: 'skill_live',
    sessionId: sessionId,
    title: 'Practicing: $skillName',
    body: 'Active session timer',
    whenWallMs: effectiveStartWallMs,
    countDown: false,
  );

  Future<bool> cancelSkillLiveTimer({required String sessionId}) =>
      cancelLiveChronometer(kind: 'skill_live', sessionId: sessionId);

  /// Rebuilds missing native schedules/live timers from restored Flutter
  /// sessions and removes records that no longer belong to an active session.
  Future<bool> reconcileActiveSessions({
    String? spendSessionId,
    String? spendTargetSessionId,
    int? spendTargetDelaySeconds,
    int? spendTargetHeadsUpDelaySeconds,
    String? spendItemName,
    int? spendCapDelaySeconds,
    int? spendCapHeadsUpDelaySeconds,
    int? spendLiveWhenWallMs,
    bool spendLiveCountDown = false,
    String? spendPausedSessionId,
    bool spendResumeAsContinue = false,
    String? chessSessionId,
    String? chessPausedSessionId,
    int? chessCheckInDelaySeconds,
    int? chessCapDelaySeconds,
    int? chessCapHeadsUpDelaySeconds,
    int? chessLiveWhenWallMs,
    String? skillSessionId,
    String? skillPausedSessionId,
    int? skillCapDelaySeconds,
    int? skillCapHeadsUpDelaySeconds,
    String? skillName,
    int? skillLiveWhenWallMs,
  }) async {
    try {
      final ok = await _channel.invokeMethod<bool>(
        'reconcileSessions',
        <String, Object?>{
          'spendSessionId': spendSessionId,
          'spendTargetSessionId': spendTargetSessionId,
          'spendTargetDelaySeconds': spendTargetDelaySeconds,
          'spendTargetHeadsUpDelaySeconds': spendTargetHeadsUpDelaySeconds,
          'spendItemName': spendItemName,
          'spendCapDelaySeconds': spendCapDelaySeconds,
          'spendCapHeadsUpDelaySeconds': spendCapHeadsUpDelaySeconds,
          'spendLiveWhenWallMs': spendLiveWhenWallMs,
          'spendLiveCountDown': spendLiveCountDown,
          'spendPausedSessionId': spendPausedSessionId,
          'spendResumeAsContinue': spendResumeAsContinue,
          'chessSessionId': chessSessionId,
          'chessPausedSessionId': chessPausedSessionId,
          'chessCheckInDelaySeconds': chessCheckInDelaySeconds,
          'chessCapDelaySeconds': chessCapDelaySeconds,
          'chessCapHeadsUpDelaySeconds': chessCapHeadsUpDelaySeconds,
          'chessLiveWhenWallMs': chessLiveWhenWallMs,
          'skillSessionId': skillSessionId,
          'skillPausedSessionId': skillPausedSessionId,
          'skillCapDelaySeconds': skillCapDelaySeconds,
          'skillCapHeadsUpDelaySeconds': skillCapHeadsUpDelaySeconds,
          'skillName': skillName,
          'skillLiveWhenWallMs': skillLiveWhenWallMs,
        },
      );
      return ok ?? false;
    } on MissingPluginException {
      // Safe no-op outside Android runtime.
      return false;
    } on PlatformException catch (error) {
      debugPrint('SessionNotificationService.reconcile failed: $error');
      return false;
    }
  }

  Future<bool> openNotificationSettings() async {
    try {
      final opened = await _channel.invokeMethod<bool>(
        'openNotificationSettings',
      );
      return opened ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
