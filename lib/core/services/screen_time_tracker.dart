import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/domain/screen_time_accumulator.dart';
import 'package:life_game/core/services/eye_break_notification_service.dart';

enum EyeBreakRequestOrigin { automaticReminder, interruptedSessionRecovery }

class ScreenTimeTracker with WidgetsBindingObserver {
  ScreenTimeTracker({
    required PreferencesManager preferences,
    ValueListenable<bool>? overlayVisibility,
    Duration Function()? monotonicNow,
    Clock? clock,
    EyeBreakNotificationService? notificationService,
    Duration restResetThreshold = const Duration(minutes: 2),
  }) : _preferences = preferences,
       _monotonicNow = monotonicNow,
       _clock = clock ?? const SystemClock(),
       _notificationService = notificationService,
       _restResetThreshold = restResetThreshold,
       _overlayVisibility = overlayVisibility {
    _overlaySuspended = overlayVisibility?.value ?? false;
    overlayVisibility?.addListener(_handleOverlayVisibilityChanged);
    final binding = WidgetsBinding.instance;
    final state = binding.lifecycleState;
    _isForeground = state == null || state == AppLifecycleState.resumed;
    binding.addObserver(this);
    final notifications = _notificationService;
    if (_isForeground && notifications != null) {
      unawaited(_restoreBreakDueOrCancel(notifications));
    }
  }

  final PreferencesManager _preferences;
  final ValueListenable<bool>? _overlayVisibility;
  final Duration Function()? _monotonicNow;
  final Clock _clock;
  final EyeBreakNotificationService? _notificationService;
  final Duration _restResetThreshold;
  final Stopwatch _stopwatch = Stopwatch()..start();
  final ScreenTimeAccumulator _accumulator = ScreenTimeAccumulator();
  final Map<Object, _ScreenTimeRegistration> _scopes = {};

  Timer? _timer;
  Timer? _retryTimer;
  Timer? _notificationPersistRetryTimer;
  Timer? _breakCompletionAckRetryTimer;
  bool _isForeground = true;
  bool _overlaySuspended = false;
  bool _breakPending = false;
  bool _breakDispatched = false;
  bool _persistingBreakDue = false;
  bool _breakCompletionAckPending = false;
  bool _breakCompletionAckPersisted = false;
  int _breakCompletionAckAttempts = 0;
  EyeBreakRequestOrigin? _breakOrigin;
  String? _recoverySessionId;
  String? _recoveryKind;
  Duration? _backgroundedAt;
  int _breakGeneration = 0;
  int _restoreGeneration = 0;
  bool _disposed = false;
  final ValueNotifier<int> longRestResetCount = ValueNotifier<int>(0);

  Duration _now() => _monotonicNow?.call() ?? _stopwatch.elapsed;

  int get activeSeconds => _accumulator.elapsed(_now()).inSeconds;
  bool get isBreakPending => _breakPending;
  EyeBreakRequestOrigin? get breakOrigin => _breakOrigin;
  String? get recoverySessionId => _recoverySessionId;

  /// A generation token protects async overlay flows from a break that was
  /// cancelled, completed, or replaced while an awaited operation was running.
  int get breakGeneration => _breakGeneration;

  bool isBreakCurrent(int generation) =>
      !_disposed && _breakPending && generation == _breakGeneration;

  bool get isTracking => _shouldTrack && _preferences.eyeBreakEnabled;

  bool get _hasActiveScope => _scopes.values.any((scope) => scope.active);

  bool get _shouldTrack =>
      !_disposed &&
      _isForeground &&
      !_overlaySuspended &&
      !_breakPending &&
      _hasActiveScope;

  void _handleOverlayVisibilityChanged() {
    if (_disposed) return;
    _overlaySuspended = _overlayVisibility?.value ?? false;
    _sync();
  }

  ScreenTimeScope watch({
    required VoidCallback onBreakDue,
    bool isActive = true,
  }) {
    if (_disposed) {
      throw StateError('ScreenTimeTracker has already been disposed.');
    }

    final token = Object();
    _scopes[token] = _ScreenTimeRegistration(
      onBreakDue: onBreakDue,
      active: isActive,
    );
    // _sync owns pending-break dispatch. Dispatching here as well can invoke
    // a callback twice when it deliberately defers the pending break.
    _sync();
    return ScreenTimeScope._(this, token);
  }

  void _setScopeActive(Object token, bool active) {
    if (_disposed) return;
    final registration = _scopes[token];
    if (registration == null || registration.active == active) return;
    registration.active = active;

    // _sync owns pending-break dispatch to guarantee one callback per pass.
    _sync();
  }

  void _removeScope(Object token) {
    if (_disposed) return;
    _scopes.remove(token);
    _sync();
  }

  void _sync() {
    if (_breakPending) {
      // Disabling reminders cancels only automatically generated reminders.
      // A session already paused for Eye Break is an outstanding recovery
      // obligation and must remain recoverable even while reminders are off.
      if (!_preferences.eyeBreakEnabled &&
          _breakOrigin == EyeBreakRequestOrigin.automaticReminder) {
        _clearPendingBreak();
        return;
      }
      _accumulator.pause(_now());
      _timer?.cancel();
      _timer = null;
      _dispatchPendingBreak();
      return;
    }

    if (_shouldTrack) {
      _accumulator.resume(_now());
      _timer ??= Timer.periodic(const Duration(milliseconds: 250), _onTick);
      return;
    }

    _accumulator.pause(_now());
    _timer?.cancel();
    _timer = null;
  }

  void requestBreak({
    EyeBreakRequestOrigin origin = EyeBreakRequestOrigin.automaticReminder,
    String? sessionId,
    String? kind,
  }) {
    if (_disposed) return;
    if (_breakPending) {
      // An interrupted session takes precedence over an automatic reminder.
      // Never downgrade a recovery request back to an optional reminder.
      if (origin == EyeBreakRequestOrigin.interruptedSessionRecovery) {
        _notificationPersistRetryTimer?.cancel();
        _notificationPersistRetryTimer = null;
        if (_retryTimer != null) {
          _retryTimer?.cancel();
          _retryTimer = null;
          _breakDispatched = false;
        }
        _breakOrigin = origin;
        if (sessionId != null && sessionId.isNotEmpty) {
          _recoverySessionId = sessionId;
        }
        if (kind != null && kind.isNotEmpty) {
          _recoveryKind = kind;
        }
        _persistBreakDue();
        _sync();
      }
      return;
    }
    _accumulator.pause(_now());
    _timer?.cancel();
    _timer = null;
    _breakPending = true;
    _breakDispatched = false;
    _breakOrigin = origin;
    _recoverySessionId =
        origin == EyeBreakRequestOrigin.interruptedSessionRecovery
        ? sessionId
        : null;
    _recoveryKind = origin == EyeBreakRequestOrigin.interruptedSessionRecovery
        ? kind
        : null;
    _breakGeneration++;
    if (origin == EyeBreakRequestOrigin.interruptedSessionRecovery ||
        _preferences.eyeBreakEnabled) {
      _persistBreakDue();
    }
    // _sync dispatches once. Calling _dispatchPendingBreak before it would
    // retry immediately when the callback invokes deferPendingBreak().
    _sync();
  }

  /// Promotes a dispatched due reminder to a durable recovery obligation
  /// before its owning session performs an asynchronous pause.
  ///
  /// Persisting this first closes the process-death window between the session
  /// pause and recording why that pause must be recovered. If Settings disables
  /// reminders while the pause is in flight, the due obligation is preserved.
  Future<bool> markPendingBreakAsInterruptedSessionRecovery({
    String? sessionId,
    String? kind,
  }) async {
    if (_disposed) return false;
    _notificationPersistRetryTimer?.cancel();
    _notificationPersistRetryTimer = null;
    if (!_breakPending) {
      _accumulator.pause(_now());
      _timer?.cancel();
      _timer = null;
      _breakPending = true;
      _breakDispatched = true;
      _breakGeneration++;
    }
    _breakOrigin = EyeBreakRequestOrigin.interruptedSessionRecovery;
    if (sessionId != null && sessionId.isNotEmpty) {
      _recoverySessionId = sessionId;
    }
    if (kind != null && kind.isNotEmpty) {
      _recoveryKind = kind;
    }

    // This write is awaited before the owning session is paused. If the
    // process dies immediately after the pause is persisted, Android already
    // has a durable recovery marker and can restore the break on cold start.
    final notifications = _notificationService;
    if (notifications == null) return true;
    try {
      final persisted = await notifications.markRecoveryBreakDue(
        sessionId: _recoverySessionId,
        kind: _recoveryKind,
      );
      if (!persisted) _persistBreakDue();
      return persisted;
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'life game screen-time tracker',
          context: ErrorDescription(
            'while durably marking an interrupted-session Eye Break',
          ),
        ),
      );
      _persistBreakDue();
      return false;
    }
  }

  /// Clears a persisted recovery break marker when its owning session is
  /// discarded or finalized outside the normal Eye Break completion path.
  Future<void> clearRecoveryBreak({String? sessionId}) async {
    final notifications = _notificationService;
    final matchesLocal =
        _breakPending &&
        _breakOrigin == EyeBreakRequestOrigin.interruptedSessionRecovery &&
        (sessionId == null ||
            sessionId.isEmpty ||
            _recoverySessionId == null ||
            _recoverySessionId == sessionId);
    if (matchesLocal) {
      _retryTimer?.cancel();
      _retryTimer = null;
      _notificationPersistRetryTimer?.cancel();
      _notificationPersistRetryTimer = null;
      _breakPending = false;
      _breakDispatched = false;
      _breakOrigin = null;
      _recoverySessionId = null;
      _recoveryKind = null;
      _breakGeneration++;
      _accumulator.reset();
    }
    if (notifications != null) {
      await notifications.clearRecoveryBreakDue(sessionId: sessionId);
      if (matchesLocal) {
        await notifications.cancelAlarmOnly();
        await notifications.cancelNotification();
      }
    }
    if (matchesLocal) _sync();
  }

  void _persistBreakDue({int attempt = 1}) {
    final notifications = _notificationService;
    final origin = _breakOrigin;
    final sessionId = _recoverySessionId;
    final kind = _recoveryKind;
    if (_disposed ||
        notifications == null ||
        _persistingBreakDue ||
        !_breakPending ||
        origin == null ||
        (origin == EyeBreakRequestOrigin.automaticReminder &&
            !_preferences.eyeBreakEnabled)) {
      return;
    }
    _persistingBreakDue = true;
    unawaited(() async {
      var persisted = false;
      try {
        persisted = origin == EyeBreakRequestOrigin.interruptedSessionRecovery
            ? await notifications.markRecoveryBreakDue(
                sessionId: sessionId,
                kind: kind,
              )
            : await notifications.markBreakDue();
      } catch (error, stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'life game screen-time tracker',
            context: ErrorDescription('while persisting an Eye Break request'),
          ),
        );
      } finally {
        _persistingBreakDue = false;
      }
      if (_disposed || !_breakPending) {
        // A reminder may have been acknowledged/cancelled while its native
        // write was still in flight. Clear a late write after it completes so
        // disabling or completing the break cannot leave a stale marker that
        // resurrects on the next cold start. dispose() deliberately leaves
        // _breakPending intact for outstanding recovery obligations, so only
        // a marker whose request was already cleared is acknowledged here.
        if (!_breakPending && persisted) {
          if (origin == EyeBreakRequestOrigin.automaticReminder) {
            await notifications.ackAutomaticBreakDue();
          } else {
            await notifications.clearRecoveryBreakDue(sessionId: sessionId);
          }
        }
        return;
      }
      // The request may have been promoted while the native write was in
      // flight. Persist the new origin before considering the hand-off done.
      if (_breakOrigin != origin ||
          (origin == EyeBreakRequestOrigin.interruptedSessionRecovery &&
              _recoverySessionId != sessionId)) {
        _persistBreakDue();
        return;
      }
      if (origin == EyeBreakRequestOrigin.automaticReminder &&
          !_preferences.eyeBreakEnabled) {
        return;
      }
      if (persisted) {
        _notificationPersistRetryTimer?.cancel();
        _notificationPersistRetryTimer = null;
        return;
      }
      if (attempt < 3) {
        _notificationPersistRetryTimer?.cancel();
        _notificationPersistRetryTimer = Timer(Duration(seconds: attempt), () {
          _notificationPersistRetryTimer = null;
          _persistBreakDue(attempt: attempt + 1);
        });
      } else {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: StateError('Could not persist the pending Eye Break.'),
            library: 'life game screen-time tracker',
            context: ErrorDescription('while persisting an Eye Break request'),
          ),
        );
      }
    }());
  }

  void _onTick(Timer timer) {
    if (!_shouldTrack) {
      _sync();
      return;
    }

    if (!_preferences.eyeBreakEnabled) {
      // Do not carry disabled time into a later re-enable. Keep the active
      // tracking segment anchored at the current tick so enabling reminders
      // starts a fresh interval without affecting the underlying work session.
      _accumulator.reset();
      _accumulator.resume(_now());
      return;
    }

    final intervalMilliseconds = Duration(
      minutes: _preferences.eyeBreakEveryMinutes,
    ).inMilliseconds;
    if (_accumulator.elapsed(_now()).inMilliseconds < intervalMilliseconds) {
      return;
    }

    _accumulator.pause(_now());
    _breakPending = true;
    _breakDispatched = false;
    _breakOrigin = EyeBreakRequestOrigin.automaticReminder;
    _recoverySessionId = null;
    _recoveryKind = null;
    _breakGeneration++;
    _persistBreakDue();
    _timer?.cancel();
    _timer = null;
    _dispatchPendingBreak();
  }

  void _dispatchPendingBreak() {
    if (!_breakPending || _breakDispatched || _disposed || !_isForeground) {
      return;
    }

    _ScreenTimeRegistration? registration;
    for (final scope in _scopes.values) {
      if (scope.active) registration = scope;
    }
    if (registration == null) return;

    _breakDispatched = true;
    try {
      registration.onBreakDue();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'life game screen-time tracker',
          context: ErrorDescription('while requesting an eye-break overlay'),
        ),
      );

      deferPendingBreak(retryDelay: const Duration(seconds: 2));
    }
  }

  /// Re-evaluates the active tracking segment immediately when the user
  /// changes the reminder interval in Settings.
  void onEyeBreakIntervalChanged() {
    if (_disposed || !_preferences.eyeBreakEnabled) return;
    if (_shouldTrack) {
      final intervalMilliseconds = Duration(
        minutes: _preferences.eyeBreakEveryMinutes,
      ).inMilliseconds;
      if (_accumulator.elapsed(_now()).inMilliseconds >= intervalMilliseconds) {
        _accumulator.pause(_now());
        _breakPending = true;
        _breakDispatched = false;
        _breakOrigin = EyeBreakRequestOrigin.automaticReminder;
        _recoverySessionId = null;
        _recoveryKind = null;
        _breakGeneration++;
        _persistBreakDue();
        _timer?.cancel();
        _timer = null;
      }
    }
    _sync();
  }

  void onEyeBreakEnabledChanged(bool enabled) {
    if (_disposed) return;
    if (!enabled && _breakOrigin == EyeBreakRequestOrigin.automaticReminder) {
      _clearPendingBreak();
      return;
    }
    // Recovery requests are not optional reminders. Disabling future
    // reminders must not clear a break whose owning session was already
    // paused and persisted for Eye Break.
    _sync();
  }

  void _clearPendingBreak() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _notificationPersistRetryTimer?.cancel();
    _notificationPersistRetryTimer = null;
    _breakPending = false;
    _breakDispatched = false;
    _breakGeneration++;
    final clearedOrigin = _breakOrigin;
    _breakOrigin = null;
    _recoverySessionId = null;
    _recoveryKind = null;
    _accumulator.reset();
    _timer?.cancel();
    _timer = null;
    final notifications = _notificationService;
    if (notifications != null) {
      if (clearedOrigin == EyeBreakRequestOrigin.automaticReminder) {
        unawaited(notifications.ackAutomaticBreakDue());
      }
      unawaited(notifications.cancelAlarmOnly());
      unawaited(notifications.cancelNotification());
    }
  }

  void deferPendingBreak({Duration? retryDelay}) {
    if (_disposed || !_breakPending) return;
    _retryTimer?.cancel();
    if (retryDelay != null && retryDelay > Duration.zero) {
      _breakDispatched = true;
      _retryTimer = Timer(retryDelay, () {
        _retryTimer = null;
        if (_disposed || !_breakPending) return;
        _breakDispatched = false;
        _sync();
      });
      return;
    }
    _retryTimer = null;
    _breakDispatched = false;
  }

  void completeBreak() {
    if (_disposed || !_breakPending) return;
    _retryTimer?.cancel();
    _retryTimer = null;
    _notificationPersistRetryTimer?.cancel();
    _notificationPersistRetryTimer = null;
    _breakPending = false;
    _breakDispatched = false;
    _breakOrigin = null;
    _recoverySessionId = null;
    _recoveryKind = null;
    _breakGeneration++;
    _accumulator.reset();
    final notifications = _notificationService;
    if (notifications != null) {
      _breakCompletionAckPending = true;
      _breakCompletionAckPersisted = false;
      _breakCompletionAckAttempts = 0;
      unawaited(_retryBreakCompletionAcknowledgement(notifications));
    }
    _sync();
  }

  Future<void> _retryBreakCompletionAcknowledgement(
    EyeBreakNotificationService notifications,
  ) async {
    if (_disposed || !_breakCompletionAckPending) return;
    _breakCompletionAckRetryTimer?.cancel();
    _breakCompletionAckRetryTimer = null;

    try {
      if (!_breakCompletionAckPersisted) {
        _breakCompletionAckPersisted = await notifications.ackBreakDue();
        if (!_breakCompletionAckPersisted) {
          throw StateError('Android did not confirm the Eye Break ACK.');
        }
      }

      final cleanupResults = await Future.wait<bool>([
        notifications.cancelAlarmOnly(),
        notifications.cancelNotification(),
      ]);
      if (cleanupResults.every((result) => result)) {
        _breakCompletionAckPending = false;
        _breakCompletionAckPersisted = false;
        _breakCompletionAckAttempts = 0;
        return;
      }
      throw StateError('Android did not confirm complete Eye Break cleanup.');
    } catch (error) {
      if (!_disposed) {
        debugPrint(
          'Eye Break completion ACK/cleanup failed; a retry is scheduled: $error',
        );
        _breakCompletionAckAttempts++;
        final delaySeconds = _breakCompletionAckAttempts >= 5
            ? 30
            : 1 << (_breakCompletionAckAttempts - 1);
        _breakCompletionAckRetryTimer = Timer(
          Duration(seconds: delaySeconds),
          () {
            _breakCompletionAckRetryTimer = null;
            unawaited(_retryBreakCompletionAcknowledgement(notifications));
          },
        );
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final wasForeground = _isForeground;
    final isBackgroundExit =
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached;

    if (state == AppLifecycleState.inactive) {
      // Transient system overlays (e.g., notification shade) should not trigger
      // exit notifications or schedule background alarms.
      _isForeground = false;
      _sync();
      return;
    }

    _isForeground = state == AppLifecycleState.resumed;
    final notifications = _notificationService;

    if (_isForeground) {
      final backgroundedAt = _backgroundedAt;
      _backgroundedAt = null;
      final tookLongRest =
          backgroundedAt != null &&
          (_now() - backgroundedAt) >= _restResetThreshold;
      if (tookLongRest) {
        _accumulator.reset();
        if (_breakPending &&
            _breakOrigin == EyeBreakRequestOrigin.automaticReminder) {
          _clearPendingBreak();
        }
        longRestResetCount.value++;
      }
      if (notifications != null) {
        unawaited(
          _restoreBreakDueOrCancel(
            notifications,
            clearAutomaticDueOnLongRest: tookLongRest,
          ),
        );
      }
    } else if (isBackgroundExit) {
      // Supersede any in-flight restore so a delayed cancelAlarmOnly cannot
      // wipe the alarm we are about to schedule.
      _restoreGeneration++;
      _backgroundedAt ??= _now();
      if ((wasForeground || _hasActiveScope || _overlaySuspended) &&
          notifications != null) {
        final isRecovery =
            _breakOrigin == EyeBreakRequestOrigin.interruptedSessionRecovery;
        if (_breakPending &&
            (_hasActiveScope || _overlaySuspended) &&
            (isRecovery || _preferences.eyeBreakEnabled)) {
          unawaited(notifications.showNow(isRecovery: isRecovery));
        } else if (!_disposed &&
            !_overlaySuspended &&
            _hasActiveScope &&
            _preferences.eyeBreakEnabled) {
          final totalSeconds = _preferences.eyeBreakEveryMinutes * 60;
          final remaining = totalSeconds - activeSeconds;
          unawaited(
            notifications.schedule(delaySeconds: remaining > 0 ? remaining : 0),
          );
        }
      }
    }
    _sync();
  }

  Future<void> _restoreBreakDueOrCancel(
    EyeBreakNotificationService notifications, {
    bool clearAutomaticDueOnLongRest = false,
  }) async {
    // A later resume (or background exit) supersedes an older, still-running
    // restore. This prevents duplicate application or stale alarm cancellation.
    final restoreGeneration = ++_restoreGeneration;
    var expectedBreakGeneration = _breakGeneration;

    bool isCurrentRestore() =>
        !_disposed &&
        restoreGeneration == _restoreGeneration &&
        expectedBreakGeneration == _breakGeneration;

    // A completed break must be durably acknowledged before any pending
    // native marker can be restored into a new in-memory break. If the native
    // write failed, keep retrying the ACK instead of resurrecting stale UI.
    if (_breakCompletionAckPending) {
      await _retryBreakCompletionAcknowledgement(notifications);
      if (!isCurrentRestore() || _breakCompletionAckPending) return;
    }

    // Recovery obligations take precedence and survive a disabled reminder
    // preference. Automatic reminders remain optional and are acknowledged
    // when the user has disabled them or returned after a long rest.
    final recoveryDue = await notifications.hasRecoveryBreakDue();
    if (!isCurrentRestore()) return;
    if (recoveryDue) {
      if (!_breakPending ||
          _breakOrigin != EyeBreakRequestOrigin.interruptedSessionRecovery) {
        requestBreak(origin: EyeBreakRequestOrigin.interruptedSessionRecovery);
      }
      expectedBreakGeneration = _breakGeneration;
      final restoredBreakGeneration = expectedBreakGeneration;
      if (_recoverySessionId == null) {
        unawaited(() async {
          final sessionId = await notifications.getRecoverySessionId();
          if (sessionId != null &&
              isCurrentRestore() &&
              isBreakCurrent(restoredBreakGeneration) &&
              _recoverySessionId == null) {
            _recoverySessionId = sessionId;
          }
        }());
      }
      await notifications.cancelAlarmOnly();
      if (!isCurrentRestore() || !isBreakCurrent(restoredBreakGeneration)) {
        return;
      }
      if (!_isForeground && (_hasActiveScope || _overlaySuspended)) {
        unawaited(notifications.showNow(isRecovery: true));
      }
      return;
    }

    final automaticDue = await notifications.hasAutomaticBreakDue();
    if (!isCurrentRestore()) return;
    var automaticDueExpiredByRest = false;
    if (automaticDue && _preferences.eyeBreakEnabled) {
      final dueCreatedAtMs = await notifications
          .getAutomaticBreakDueCreatedAtMs();
      if (!isCurrentRestore()) return;
      if (dueCreatedAtMs != null) {
        final nowWallMs = _clock.now().toUtc().millisecondsSinceEpoch;
        final restedForMs = nowWallMs - dueCreatedAtMs;
        automaticDueExpiredByRest =
            restedForMs >= _restResetThreshold.inMilliseconds;
      }
    }

    // The in-memory background timestamp is lost when Android kills only the
    // Flutter process. The durable native due timestamp closes that gap: after
    // the same long-rest threshold, an automatic reminder is acknowledged;
    // recovery breaks are checked above and are never expired this way.
    if (automaticDue &&
        _preferences.eyeBreakEnabled &&
        !clearAutomaticDueOnLongRest &&
        !automaticDueExpiredByRest) {
      if (!_breakPending) {
        requestBreak(origin: EyeBreakRequestOrigin.automaticReminder);
      }
      expectedBreakGeneration = _breakGeneration;
      final restoredBreakGeneration = expectedBreakGeneration;
      await notifications.cancelAlarmOnly();
      if (!isCurrentRestore() || !isBreakCurrent(restoredBreakGeneration)) {
        return;
      }
      if (!_isForeground && (_hasActiveScope || _overlaySuspended)) {
        unawaited(notifications.showNow());
      }
      return;
    }

    if (automaticDue &&
        (!_preferences.eyeBreakEnabled ||
            clearAutomaticDueOnLongRest ||
            automaticDueExpiredByRest)) {
      final acknowledged = await notifications.ackAutomaticBreakDue();
      if (!isCurrentRestore()) return;
      if (!acknowledged) {
        // Do not hide the durable native reminder if acknowledging it failed.
        // A later resume retries this recovery path.
        return;
      }
      await notifications.cancelNotification();
      if (!isCurrentRestore()) return;
    }
    await notifications.cancelAlarmOnly();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _overlayVisibility?.removeListener(_handleOverlayVisibilityChanged);
    _timer?.cancel();
    _retryTimer?.cancel();
    _retryTimer = null;
    _notificationPersistRetryTimer?.cancel();
    _notificationPersistRetryTimer = null;
    _breakCompletionAckRetryTimer?.cancel();
    _breakCompletionAckRetryTimer = null;
    _timer = null;
    _accumulator.pause(_now());
    _scopes.clear();
    longRestResetCount.dispose();
    final notifications = _notificationService;
    if (notifications != null) unawaited(notifications.cancelAlarmOnly());
  }
}

class ScreenTimeScope {
  ScreenTimeScope._(this._tracker, this._token);

  final ScreenTimeTracker _tracker;
  final Object _token;
  bool _disposed = false;

  void setActive(bool active) {
    if (_disposed) return;
    _tracker._setScopeActive(_token, active);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _tracker._removeScope(_token);
  }
}

class _ScreenTimeRegistration {
  _ScreenTimeRegistration({required this.onBreakDue, required this.active});

  final VoidCallback onBreakDue;
  bool active;
}
