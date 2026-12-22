import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'notification_tap_event.dart';

/// Lightweight MethodChannel bridge for scheduling status-bar Eye Break
/// notifications when the user moves outside the app on Android.
class EyeBreakNotificationService {
  const EyeBreakNotificationService({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(_channelName);

  static const String _channelName = 'com.example.game/eye_break_notification';

  final MethodChannel _channel;

  Future<bool> requestPermission() async {
    try {
      final granted = await _channel.invokeMethod<bool>('requestPermission');
      return granted ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> schedule({required int delaySeconds}) async {
    try {
      await _channel.invokeMethod<void>('schedule', <String, Object>{
        'delaySeconds': delaySeconds < 0 ? 0 : delaySeconds,
      });
    } on MissingPluginException {
      // Safe no-op outside Android runtime.
    } on PlatformException catch (error) {
      debugPrint('EyeBreakNotificationService.schedule failed: $error');
    }
  }

  Future<void> setEnabled(bool enabled) async {
    try {
      await _channel.invokeMethod<void>('setEnabled', <String, Object>{
        'enabled': enabled,
      });
    } on MissingPluginException {
      // Safe no-op outside Android runtime.
    } on PlatformException catch (error) {
      debugPrint('EyeBreakNotificationService.setEnabled failed: $error');
    }
  }

  /// Cancels only the scheduled AlarmManager trigger, leaving any visible
  /// status-bar notification intact until explicitly dismissed.
  Future<void> cancelAlarmOnly() async {
    try {
      await _channel.invokeMethod<void>('cancelAlarmOnly');
    } on MissingPluginException {
      // Safe no-op outside Android runtime.
    } on PlatformException catch (error) {
      debugPrint('EyeBreakNotificationService.cancelAlarmOnly failed: $error');
    }
  }

  /// Dismisses any visible Eye Break status-bar notification without clearing
  /// persisted due flags.
  Future<void> cancelNotification() async {
    try {
      await _channel.invokeMethod<void>('cancelNotification');
    } on MissingPluginException {
      // Safe no-op outside Android runtime.
    } on PlatformException catch (error) {
      debugPrint(
        'EyeBreakNotificationService.cancelNotification failed: $error',
      );
    }
  }

  Future<void> cancel() async {
    try {
      await _channel.invokeMethod<void>('cancel');
    } on MissingPluginException {
      // Safe no-op outside Android runtime.
    } on PlatformException catch (error) {
      debugPrint('EyeBreakNotificationService.cancel failed: $error');
    }
  }

  Future<bool> markBreakDue() async {
    try {
      final persisted = await _channel.invokeMethod<bool>('markBreakDue');
      return persisted ?? false;
    } on MissingPluginException {
      // There is no Android notification store on non-Android platforms.
      return false;
    } on PlatformException catch (error) {
      debugPrint('EyeBreakNotificationService.markBreakDue failed: $error');
      return false;
    }
  }

  Future<bool> hasBreakDue() async {
    try {
      final due = await _channel.invokeMethod<bool>('hasBreakDue');
      return due ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> hasAutomaticBreakDue() async {
    try {
      final due = await _channel.invokeMethod<bool>('hasAutomaticBreakDue');
      return due ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> hasRecoveryBreakDue() async {
    try {
      final due = await _channel.invokeMethod<bool>('hasRecoveryBreakDue');
      return due ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<String?> getRecoverySessionId() async {
    try {
      final sessionId = await _channel.invokeMethod<String>(
        'getRecoverySessionId',
      );
      return sessionId == null || sessionId.isEmpty ? null : sessionId;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<bool> markRecoveryBreakDue({String? sessionId, String? kind}) async {
    try {
      final args = <String, Object>{
        if (sessionId != null && sessionId.isNotEmpty) 'sessionId': sessionId,
        if (kind != null && kind.isNotEmpty) 'kind': kind,
      };
      final persisted = await _channel.invokeMethod<bool>(
        'markRecoveryBreakDue',
        args.isEmpty ? null : args,
      );
      return persisted ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (error) {
      debugPrint(
        'EyeBreakNotificationService.markRecoveryBreakDue failed: $error',
      );
      return false;
    }
  }

  Future<bool> clearRecoveryBreakDue({String? sessionId}) async {
    try {
      final args = <String, Object>{
        if (sessionId != null && sessionId.isNotEmpty) 'sessionId': sessionId,
      };
      final cleared = await _channel.invokeMethod<bool>(
        'clearRecoveryBreakDue',
        args.isEmpty ? null : args,
      );
      return cleared ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (error) {
      debugPrint(
        'EyeBreakNotificationService.clearRecoveryBreakDue failed: $error',
      );
      return false;
    }
  }

  Future<bool> ackAutomaticBreakDue() async {
    try {
      final acknowledged = await _channel.invokeMethod<bool>(
        'ackAutomaticBreakDue',
      );
      return acknowledged ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (error) {
      debugPrint(
        'EyeBreakNotificationService.ackAutomaticBreakDue failed: $error',
      );
      return false;
    }
  }

  Future<void> ackBreakDue() async {
    try {
      await _channel.invokeMethod<void>('ackBreakDue');
    } on MissingPluginException {
      // Safe no-op outside Android runtime.
    } on PlatformException catch (error) {
      debugPrint('EyeBreakNotificationService.ackBreakDue failed: $error');
    }
  }

  Future<bool> consumeBreakDue() async {
    try {
      final due = await _channel.invokeMethod<bool>('consumeBreakDue');
      return due ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> showNow({bool isRecovery = false}) async {
    try {
      await _channel.invokeMethod<void>('showNow', <String, Object>{
        'isRecovery': isRecovery,
      });
    } on MissingPluginException {
      // Safe no-op outside Android runtime.
    } on PlatformException catch (error) {
      debugPrint('EyeBreakNotificationService.showNow failed: $error');
    }
  }

  Future<List<NotificationTapEvent>> peekPendingNotificationTaps() async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>(
        'peekPendingNotificationTaps',
      );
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
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }

  Future<bool> acknowledgeNotificationTap(String id) async {
    if (id.isEmpty) return false;
    try {
      final acknowledged = await _channel.invokeMethod<bool>(
        'ackNotificationTap',
        <String, Object>{'id': id},
      );
      return acknowledged ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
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
