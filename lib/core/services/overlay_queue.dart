import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';


class OverlayQueue {
  final Queue<_QueuedOverlay> _priority = Queue<_QueuedOverlay>();
  final Queue<_QueuedOverlay> _normal = Queue<_QueuedOverlay>();
  final ValueNotifier<bool> _visibility = ValueNotifier<bool>(false);

  bool _draining = false;
  bool _disposed = false;
  _QueuedOverlay? _activeTask;

  ValueListenable<bool> get visibility => _visibility;
  bool get isVisible => _visibility.value;

  Future<T?> enqueue<T>(
    Future<T?> Function() present, {
    bool priority = false,
    bool Function()? onPriorityRequest,
  }) {
    if (_disposed) {
      return Future<T?>.error(
        StateError('OverlayQueue has already been disposed.'),
      );
    }

    final task = _OverlayTask<T>(
      present,
      isPriority: priority,
      onPriorityRequest: onPriorityRequest,
    );
    (priority ? _priority : _normal).add(task);
    _setVisible(true);
    if (priority) _activeTask?.requestPriority();
    _scheduleDrain();
    return task.result;
  }

  void _scheduleDrain() {
    if (_draining || _disposed) return;
    unawaited(_drain());
  }

  Future<void> _drain() async {
    if (_draining || _disposed) return;
    _draining = true;

    try {
      while (!_disposed && (_priority.isNotEmpty || _normal.isNotEmpty)) {
        final task = _priority.isNotEmpty
            ? _priority.removeFirst()
            : _normal.removeFirst();
        _activeTask = task;
        try {
          final completed = await task.run();
          if (!completed && !_disposed) {

            _normal.addFirst(task);
          }
        } finally {
          if (identical(_activeTask, task)) _activeTask = null;
        }
      }
    } finally {
      _draining = false;
      if (!_disposed) {
        final hasPending = _priority.isNotEmpty || _normal.isNotEmpty;
        _setVisible(hasPending);
        if (hasPending) _scheduleDrain();
      }
    }
  }

  void _setVisible(bool visible) {
    if (!_disposed && _visibility.value != visible) {
      _visibility.value = visible;
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    final error = StateError('OverlayQueue was disposed before presentation.');
    final stackTrace = StackTrace.current;
    _activeTask?.fail(error, stackTrace);
    for (final task in [..._priority, ..._normal]) {
      task.fail(error, stackTrace);
    }
    _priority.clear();
    _normal.clear();
    _visibility.dispose();
  }
}

abstract interface class _QueuedOverlay {
  bool get isPriority;


  Future<bool> run();
  bool requestPriority();
  void fail(Object error, StackTrace stackTrace);
}

class _OverlayTask<T> implements _QueuedOverlay {
  _OverlayTask(
    this._present, {
    required this.isPriority,
    required this.onPriorityRequest,
  });

  final Future<T?> Function() _present;
  @override
  final bool isPriority;
  final bool Function()? onPriorityRequest;
  bool _priorityRequested = false;
  bool _interruptedByPriority = false;
  final Completer<T?> _completer = Completer<T?>();

  Future<T?> get result => _completer.future;

  @override
  bool requestPriority() {
    if (isPriority || _priorityRequested || _completer.isCompleted) {
      return false;
    }
    _priorityRequested = true;
    try {
      _interruptedByPriority = onPriorityRequest?.call() ?? false;
      return _interruptedByPriority;
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'life game overlay queue',
          context: ErrorDescription(
            'while requesting dismissal of an active normal overlay',
          ),
        ),
      );
      return false;
    }
  }

  @override
  Future<bool> run() async {
    if (_completer.isCompleted) return true;
    try {
      final value = await _present();
      if (_completer.isCompleted) return true;
      if (_interruptedByPriority) {
        _interruptedByPriority = false;
        _priorityRequested = false;
        return false;
      }
      _completer.complete(value);
    } catch (error, stackTrace) {
      if (!_completer.isCompleted) {
        _completer.completeError(error, stackTrace);
      }
    }
    return true;
  }

  @override
  void fail(Object error, StackTrace stackTrace) {
    if (_completer.isCompleted) return;
    _completer.completeError(error, stackTrace);
  }
}
