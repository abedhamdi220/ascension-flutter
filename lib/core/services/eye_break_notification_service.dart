import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'notification_tap_event.dart';

enum EyeBreakNotificationFailureKind {
  /// The native channel is not registered (expected on unsupported platforms
  /// and in tests that do not install a channel handler).
  missingPlugin,

  /// Android registered the channel but an operation failed inside the native
  /// implementation (for example AlarmManager or persistence failure).
  platformFailure,
}

@immutable
class EyeBreakNotificationFailure {
  const EyeBreakNotificationFailure({
    required this.operation,
    required this.kind,
    this.code,
    this.message,
  });

  final String operation;
  final EyeBreakNotificationFailureKind kind;
  final String? code;
  final String? message;
}

typedef EyeBreakNotificationFailureReporter = void Function(
  EyeBreakNotificationFailure failure,
);

/// Lightweight MethodChannel bridge for scheduling status-bar Eye Break
/// notifications when the user moves outside the app on Android.
///
/// The public methods intentionally retain their safe fallback return values.
/// [onFailure] provides structured diagnostics so callers and tests can tell
/// an unavailable native plugin from an actual Android platform failure.
class EyeBreakNotificationService {
  const EyeBreakNotificationService({MethodChannel? channel, this.onFailure})
    : _channel = channel ?? const MethodChannel(_channelName);

  static const String _channelName = 'com.example.game/eye_break_notification';

  final MethodChannel _channel;
  final EyeBreakNotificationFailureReporter? onFailure;

  Future<T?> _invoke<T>(String operation, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(operation, arguments);
    } on MissingPluginException catch (error) {
      _reportFailure(
        EyeBreakNotificationFailure(
          operation: operation,
          kind: EyeBreakNotificationFailureKind.missingPlugin,
          message: error.message,
        ),
      );
      return null;
    } on PlatformException catch (error) {
      final failure = EyeBreakNotificationFailure(
        operation: operation,
        kind: EyeBreakNotificationFailureKind.platformFailure,
        code: error.code,
        message: error.message ?? error.details?.toString(),
      );
      _reportFailure(failure);
      debugPrint(
        'EyeBreakNotificationService.$operation failed on platform '
        '[${error.code}]: ${error.message ?? error.details ?? error}',
      );
      return null;
    }
  }

  void _reportFailure(EyeBreakNotificationFailure failure) {
    if (failure.kind == EyeBreakNotificationFailureKind.missingPlugin &&
        onFailure == null) {
      debugPrint(
        'EyeBreakNotificationService.${failure.operation} unavailable: '
        'the native MethodChannel is not registered.',
      );
    }
    try {
      onFailure?.call(failure);
    } catch (error, stackTrace) {
      debugPrint(
        'EyeBreakNotificationService diagnostic callback failed: '
        '$error\n$stackTrace',
      );
    }
  }

  Future<bool> requestPermission() async =>
      await _invoke<bool>('requestPermission') ?? false;

  Future<bool> schedule({required int delaySeconds}) async =>
      await _invoke<bool>('schedule', <String, Object>{
        'delaySeconds': delaySeconds < 0 ? 0 : delaySeconds,
      }) ??
      false;

  Future<bool> setEnabled(bool enabled) async =>
      await _invoke<bool>('setEnabled', <String, Object>{'enabled': enabled}) ??
      false;

  /// Cancels only the scheduled AlarmManager trigger, leaving any visible
  /// status-bar notification intact until explicitly dismissed.
  Future<bool> cancelAlarmOnly() async =>
      await _invoke<bool>('cancelAlarmOnly') ?? false;

  /// Dismisses any visible Eye Break status-bar notification without clearing
  /// persisted due flags.
  Future<bool> cancelNotification() async =>
      await _invoke<bool>('cancelNotification') ?? false;

  Future<bool> cancel() async => await _invoke<bool>('cancel') ?? false;

  Future<bool> markBreakDue() async =>
      await _invoke<bool>('markBreakDue') ?? false;

  Future<bool> hasBreakDue() async =>
      await _invoke<bool>('hasBreakDue') ?? false;

  Future<bool> hasAutomaticBreakDue() async =>
      await _invoke<bool>('hasAutomaticBreakDue') ?? false;

  /// Wall-clock timestamp at which Android persisted the current automatic
  /// Eye Break obligation. This lets a fresh Flutter process distinguish a
  /// long rest from an interrupted foreground session without relying on the
  /// lost in-memory background timestamp.
  Future<int?> getAutomaticBreakDueCreatedAtMs() async {
    final createdAt = await _invoke<int>('getAutomaticBreakDueCreatedAtMs');
    return createdAt != null && createdAt > 0 ? createdAt : null;
  }

  Future<bool> hasRecoveryBreakDue() async =>
      await _invoke<bool>('hasRecoveryBreakDue') ?? false;

  Future<String?> getRecoverySessionId() async {
    final sessionId = await _invoke<String>('getRecoverySessionId');
    return sessionId == null || sessionId.isEmpty ? null : sessionId;
  }

  Future<bool> markRecoveryBreakDue({String? sessionId, String? kind}) async {
    final args = <String, Object>{
      if (sessionId != null && sessionId.isNotEmpty) 'sessionId': sessionId,
      if (kind != null && kind.isNotEmpty) 'kind': kind,
    };
    return await _invoke<bool>(
          'markRecoveryBreakDue',
          args.isEmpty ? null : args,
        ) ??
        false;
  }

  Future<bool> clearRecoveryBreakDue({String? sessionId}) async {
    final args = <String, Object>{
      if (sessionId != null && sessionId.isNotEmpty) 'sessionId': sessionId,
    };
    return await _invoke<bool>(
          'clearRecoveryBreakDue',
          args.isEmpty ? null : args,
        ) ??
        false;
  }

  Future<bool> ackAutomaticBreakDue() async =>
      await _invoke<bool>('ackAutomaticBreakDue') ?? false;

  Future<bool> ackBreakDue() async =>
      await _invoke<bool>('ackBreakDue') ?? false;

  Future<bool> consumeBreakDue() async =>
      await _invoke<bool>('consumeBreakDue') ?? false;

  Future<bool> showNow({bool isRecovery = false}) async =>
      await _invoke<bool>('showNow', <String, Object>{
        'isRecovery': isRecovery,
      }) ??
      false;

  Future<List<NotificationTapEvent>> peekPendingNotificationTaps() async {
    final raw = await _invoke<List<dynamic>>('peekPendingNotificationTaps');
    if (raw == null) return const [];
    return raw
        .map((entry) {
          if (entry is! Map) return null;
          final id = entry['id'];
          final payload = entry['payload'];
          if (id is! String ||
              id.isEmpty ||
              payload is! String ||
              payload.isEmpty) {
            return null;
          }
          return NotificationTapEvent(id: id, payload: payload);
        })
        .whereType<NotificationTapEvent>()
        .toList(growable: false);
  }

  Future<bool> acknowledgeNotificationTap(String id) async {
    if (id.isEmpty) return false;
    return await _invoke<bool>('ackNotificationTap', <String, Object>{
          'id': id,
        }) ??
        false;
  }

  void setOnNotificationTap(
    void Function(NotificationTapEvent event)? handler,
  ) {
    if (handler == null) {
      _channel.setMethodCallHandler(null);
      return;
    }
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'onNotificationTap') return;
      final arguments = call.arguments;
      if (arguments is Map) {
        final id = arguments['id'];
        final payload = arguments['payload'];
        if (id is String &&
            id.isNotEmpty &&
            payload is String &&
            payload.isNotEmpty) {
          handler(NotificationTapEvent(id: id, payload: payload));
        }
      }
    });
  }
}
