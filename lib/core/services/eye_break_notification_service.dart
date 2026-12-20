import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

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

  Future<void> cancelAlarmOnly() async {
    try {
      await _channel.invokeMethod<void>('cancelAlarmOnly');
    } on MissingPluginException {
      // Safe no-op outside Android runtime.
    } on PlatformException catch (error) {
      debugPrint('EyeBreakNotificationService.cancelAlarmOnly failed: $error');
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

  Future<bool> markRecoveryBreakDue() async {
    try {
      final persisted = await _channel.invokeMethod<bool>('markRecoveryBreakDue');
      return persisted ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (error) {
      debugPrint('EyeBreakNotificationService.markRecoveryBreakDue failed: $error');
      return false;
    }
  }

  Future<bool> ackAutomaticBreakDue() async {
    try {
      final acknowledged = await _channel.invokeMethod<bool>('ackAutomaticBreakDue');
      return acknowledged ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (error) {
      debugPrint('EyeBreakNotificationService.ackAutomaticBreakDue failed: $error');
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

  Future<void> showNow() async {
    try {
      await _channel.invokeMethod<void>('showNow');
    } on MissingPluginException {
      // Safe no-op outside Android runtime.
    } on PlatformException catch (error) {
      debugPrint('EyeBreakNotificationService.showNow failed: $error');
    }
  }
}
