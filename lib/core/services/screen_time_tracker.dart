import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/domain/screen_time_accumulator.dart';

class ScreenTimeTracker with WidgetsBindingObserver {
  ScreenTimeTracker({
    required this._preferences,
    ValueListenable<bool>? overlayVisibility,
    this._monotonicNow,
  }) : _overlayVisibility = overlayVisibility {
    _overlaySuspended = overlayVisibility?.value ?? false;
    overlayVisibility?.addListener(_handleOverlayVisibilityChanged);
    final binding = WidgetsBinding.instance;
    final state = binding.lifecycleState;
    _isForeground = state == null || state == AppLifecycleState.resumed;
    binding.addObserver(this);
  }

  final PreferencesManager _preferences;
  final ValueListenable<bool>? _overlayVisibility;
  final Duration Function()? _monotonicNow;
  final Stopwatch _stopwatch = Stopwatch()..start();
  final ScreenTimeAccumulator _accumulator = ScreenTimeAccumulator();
  final Map<Object, _ScreenTimeRegistration> _scopes = {};

  Timer? _timer;
  bool _isForeground = true;
  bool _overlaySuspended = false;
  bool _breakPending = false;
  bool _breakDispatched = false;
  bool _disposed = false;

  Duration _now() => _monotonicNow?.call() ?? _stopwatch.elapsed;

  int get activeSeconds => _accumulator.elapsed(_now()).inSeconds;
  bool get isBreakPending => _breakPending;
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

  void requestBreak() {
    if (_disposed || _breakPending) return;
    _accumulator.pause(_now());
    _timer?.cancel();
    _timer = null;
    _breakPending = true;
    _breakDispatched = false;
    // _sync dispatches once. Calling _dispatchPendingBreak before it would
    // retry immediately when the callback invokes deferPendingBreak().
    _sync();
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

      completeBreak();
    }
  }

  void deferPendingBreak() {
    if (_disposed || !_breakPending) return;
    _breakDispatched = false;
  }

  void completeBreak() {
    if (_disposed || !_breakPending) return;
    _breakPending = false;
    _breakDispatched = false;
    _accumulator.reset();
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isForeground = state == AppLifecycleState.resumed;
    _sync();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _overlayVisibility?.removeListener(_handleOverlayVisibilityChanged);
    _timer?.cancel();
    _timer = null;
    _accumulator.pause(_now());
    _scopes.clear();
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
