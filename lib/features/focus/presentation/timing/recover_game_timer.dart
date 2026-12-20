/// Measures active in-app time for Recover games.
///
/// [Stopwatch] uses a monotonic source, so wall-clock changes cannot inflate
/// or reduce a game's duration. The UI pauses it when the app leaves the
/// resumed lifecycle state and resumes it when the app returns.
class RecoverGameTimer {
  final Stopwatch _stopwatch = Stopwatch();

  Duration get elapsed => _stopwatch.elapsed;
  int get elapsedMilliseconds => _stopwatch.elapsedMilliseconds;
  int get elapsedSeconds => _stopwatch.elapsed.inSeconds;
  bool get isRunning => _stopwatch.isRunning;

  /// Starts or resumes accumulation without resetting the previous duration.
  void resume() => _stopwatch.start();

  /// Freezes the accumulated duration until [resume] is called.
  void pause() => _stopwatch.stop();

  /// Starts a fresh timing interval, used when a new Stroop round begins.
  void restart() {
    _stopwatch
      ..stop()
      ..reset()
      ..start();
  }
}
