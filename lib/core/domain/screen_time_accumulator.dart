
class ScreenTimeAccumulator {
  int _completedMilliseconds = 0;
  Duration? _segmentStartedAt;

  bool get isRunning => _segmentStartedAt != null;

  Duration elapsed(Duration now) {
    final start = _segmentStartedAt;
    if (start == null) {
      return Duration(milliseconds: _completedMilliseconds);
    }

    final segmentMilliseconds = (now - start).inMilliseconds;
    return Duration(
      milliseconds:
          _completedMilliseconds +
          (segmentMilliseconds > 0 ? segmentMilliseconds : 0),
    );
  }

  void resume(Duration now) {
    _segmentStartedAt ??= now;
  }

  void pause(Duration now) {
    final start = _segmentStartedAt;
    if (start == null) return;

    final segmentMilliseconds = (now - start).inMilliseconds;
    if (segmentMilliseconds > 0) {
      _completedMilliseconds += segmentMilliseconds;
    }
    _segmentStartedAt = null;
  }

  void reset() {
    _completedMilliseconds = 0;
    _segmentStartedAt = null;
  }
}
