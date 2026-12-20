import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:life_game/core/domain/focus_rules.dart';
import 'package:life_game/core/mixins/safe_notify_mixin.dart';
import 'package:life_game/features/focus/presentation/timing/recover_game_timer.dart';

/// Owns Schulte board state and active-time measurement.
/// Attention is deliberately not changed here; the screen delegates the
/// completed score to the Focus feature controller.
class SchulteController extends ChangeNotifier with SafeNotifyMixin {
  SchulteController({
    Random? random,
    bool initiallyResumed = true,
    int gridSize = FocusRules.schulteGridSize,
  }) : _random = random ?? Random.secure(),
       _isAppResumed = initiallyResumed,
       _gridSize = gridSize < 2 ? FocusRules.schulteGridSize : gridSize {
    _generateBoard();

    if (_isAppResumed) {
      _gameTimer.resume();
      _startTicker();
    }
  }

  final Random _random;
  final RecoverGameTimer _gameTimer = RecoverGameTimer();
  late List<int> _numbers;
  late List<int> _numbersView;
  Timer? _ticker;
  int _gridSize;
  int _nextNumber = 1;
  int _displayedSeconds = 0;
  int _cycle = 1;
  bool _isAppResumed;
  bool _isFinishing = false;

  int get gridSize => _gridSize;
  int get cellCount => _gridSize * _gridSize;
  List<int> get numbers => _numbersView;
  int get nextNumber => _nextNumber;
  int get cycle => _cycle;
  int get elapsedSeconds => _gameTimer.elapsedSeconds;
  int get elapsedMilliseconds => _gameTimer.elapsedMilliseconds;
  bool get isAppResumed => _isAppResumed;
  bool get isFinishing => _isFinishing;
  bool get isComplete => _isFinishing;

  void _generateBoard() {
    _numbers = List<int>.generate(
      cellCount,
      (index) => index + 1,
    )..shuffle(_random);
    _numbersView = List<int>.unmodifiable(_numbers);
  }

  /// Changes the grid dimensions (e.g., 5x5, 6x6, ..., 10x10) and resets the
  /// current focus cycle cleanly.
  void setGridSize(int size) {
    final safeSize = size.clamp(2, 10).toInt();
    if (_gridSize == safeSize && !_isFinishing && _nextNumber == 1) return;

    _gridSize = safeSize;
    _cycle = 1;
    _resetRound();
    notifyListeners();
  }

  /// Starts a fresh board as the next cycle while preserving the chosen grid
  /// size. Passing [isAppResumed] keeps the timer aligned with the live app
  /// lifecycle even if the app was backgrounded during the result or replay
  /// dialog while `_isFinishing` was `true`.
  void restart({bool? isAppResumed}) {
    if (isAppResumed != null) {
      _isAppResumed = isAppResumed;
    }
    _cycle++;
    _resetRound();
    notifyListeners();
  }

  void _resetRound() {
    _nextNumber = 1;
    _displayedSeconds = 0;
    _isFinishing = false;
    _generateBoard();

    _gameTimer.restart();
    if (!_isAppResumed) {
      _gameTimer.pause();
      _stopTicker();
    } else {
      _startTicker();
    }
  }

  /// Returns true only when the final valid number has been selected.
  bool selectNumber(int number) {
    if (_isFinishing ||
        !_isAppResumed ||
        isComplete ||
        number != _nextNumber) {
      return false;
    }

    if (_nextNumber < cellCount) {
      _nextNumber++;
      notifyListeners();
      return false;
    }

    _isFinishing = true;
    _gameTimer.pause();
    _stopTicker();
    notifyListeners();
    return true;
  }

  /// Pauses active time while the application is not resumed.
  void setAppResumed(bool resumed) {
    if (_isAppResumed == resumed || _isFinishing) return;
    _isAppResumed = resumed;

    if (resumed) {
      _gameTimer.resume();
      _refreshElapsed(notify: false);
      _startTicker();
    } else {
      _gameTimer.pause();
      _stopTicker();
      _refreshElapsed(notify: false);
    }
    notifyListeners();
  }

  void _startTicker() {
    if (!_isAppResumed || _isFinishing || _ticker != null) return;
    _ticker = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => _refreshElapsed(),
    );
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _refreshElapsed({bool notify = true}) {
    if (isDisposed || _isFinishing) return;
    final currentSeconds = _gameTimer.elapsedSeconds;
    if (currentSeconds == _displayedSeconds) return;
    _displayedSeconds = currentSeconds;
    if (notify) notifyListeners();
  }

  @override
  void dispose() {
    _gameTimer.pause();
    _stopTicker();
    super.dispose();
  }
}