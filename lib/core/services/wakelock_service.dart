import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Coordinates the process-wide wakelock across routes and overlays.
///
/// Every screen that needs the display to remain awake must acquire the lock
/// with its own stable owner token and release that same token when it no
/// longer needs it. Releasing one owner never disables a lock still needed by
/// another route (for example, an Eye Break overlay above a skill session).
class WakelockService {
  WakelockService({
    Future<void> Function()? enable,
    Future<void> Function()? disable,
  }) : _enable = enable ?? _enablePlatform,
       _disable = disable ?? _disablePlatform;

  static final WakelockService instance = WakelockService();

  final Future<void> Function() _enable;
  final Future<void> Function() _disable;
  final Set<Object> _owners = <Object>{};
  Future<void> _mutationTail = Future<void>.value();
  bool? _platformEnabled;

  @visibleForTesting
  int get activeOwnerCount => _owners.length;

  @visibleForTesting
  bool? get platformEnabled => _platformEnabled;

  /// Adds or removes [owner] from the active owner set.
  ///
  /// Repeated acquire/release calls are idempotent. Platform failures are
  /// reported but swallowed because wakelock is an enhancement, not a session
  /// persistence or timing dependency. A failed platform call leaves the
  /// applied state unknown so a later owner update can retry reconciliation.
  Future<void> setOwnerEnabled(Object owner, {required bool enabled}) {
    return _serialize(() async {
      if (enabled) {
        _owners.add(owner);
      } else {
        _owners.remove(owner);
      }

      final shouldBeEnabled = _owners.isNotEmpty;
      if (_platformEnabled == shouldBeEnabled) return;

      try {
        if (shouldBeEnabled) {
          await _enable();
        } else {
          await _disable();
        }
        _platformEnabled = shouldBeEnabled;
      } catch (error, stackTrace) {
        _platformEnabled = null;
        debugPrint(
          'WakelockService ${shouldBeEnabled ? 'enable' : 'disable'} failed: '
          '$error\n$stackTrace',
        );
      }
    });
  }

  Future<void> _serialize(Future<void> Function() action) {
    final completer = Completer<void>();
    _mutationTail = _mutationTail.then((_) async {
      try {
        await action();
      } catch (error, stackTrace) {
        // Keep the queue usable even if an unexpected coordinator error occurs.
        debugPrint('WakelockService mutation failed: $error\n$stackTrace');
      } finally {
        completer.complete();
      }
    });
    return completer.future;
  }

  static Future<void> _enablePlatform() => WakelockPlus.enable();

  static Future<void> _disablePlatform() => WakelockPlus.disable();
}
