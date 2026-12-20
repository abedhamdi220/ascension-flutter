import 'package:life_game/core/domain/screen_time_accumulator.dart';

/// Measures the actual foreground duration of an Eye Break.
///
/// The elapsed value is monotonic and can be paused/resumed across app
/// lifecycle transitions without counting time spent in the background.
class EyeBreakCountdown {
  EyeBreakCountdown({this._monotonicNow});

  final Duration Function()? _monotonicNow;
  final Stopwatch _stopwatch = Stopwatch()..start();
  final ScreenTimeAccumulator _accumulator = ScreenTimeAccumulator();
  bool _disposed = false;

  Duration _now() => _monotonicNow?.call() ?? _stopwatch.elapsed;

  Duration get elapsed => _accumulator.elapsed(_now());
  bool get isRunning => _accumulator.isRunning;

  void resume() {
    if (_disposed) return;
    _accumulator.resume(_now());
  }

  void pause() {
    if (_disposed) return;
    _accumulator.pause(_now());
  }

  void dispose() {
    if (_disposed) return;
    _accumulator.pause(_now());
    _disposed = true;
    _stopwatch.stop();
  }
}
