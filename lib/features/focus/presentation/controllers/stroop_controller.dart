import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:life_game/core/mixins/safe_notify_mixin.dart';
import 'package:life_game/features/focus/presentation/timing/recover_game_timer.dart';

enum StroopMode { color, word }

/// Owns the 15-round, 6-color Stroop challenge where each round randomly
/// asks for either the ink COLOR or the written WORD, never matches word
/// to ink color, avoids consecutive repeats, and shuffles button order.
class StroopController extends ChangeNotifier with SafeNotifyMixin {
  StroopController({
    Random? random,
    bool initiallyResumed = true,
    this.totalRounds = defaultRounds,
    this.colorCount = defaultColorCount,
    this.roundDurationMs = defaultRoundDurationMs,
  }) : _random = random ?? Random.secure(),
       _isAppResumed = initiallyResumed {
    _createRound();
    if (_isAppResumed) _roundTimer.restart();
  }

  static const int defaultRounds = 15;
  static const int defaultColorCount = 6;
  static const int defaultRoundDurationMs = 5000;

  final Random _random;
  final RecoverGameTimer _roundTimer = RecoverGameTimer();
  final int totalRounds;
  final int colorCount;
  final int roundDurationMs;

  StroopMode _mode = StroopMode.color;
  int _roundIndex = 0;
  int _cycle = 1;
  int _correctAnswers = 0;
  int _score = 0;
  int _streak = 0;
  int _bestStreak = 0;
  int _totalResponseMilliseconds = 0;
  int _wordIndex = 0;
  int _inkIndex = 1;
  int? _lastWordIndex;
  int? _lastInkIndex;
  late List<int> _buttonOrder;
  late List<int> _buttonOrderView;
  late List<int> _buttonBgOrder;
  late List<int> _buttonBgOrderView;
  bool _isAppResumed;
  bool _isFinishing = false;

  StroopMode get mode => _mode;
  bool get isColorRound => _mode == StroopMode.color;
  int get roundIndex => _roundIndex;
  int get roundNumber => _roundIndex + 1;
  int get cycle => _cycle;
  int get correctAnswers => _correctAnswers;
  int get score => _score;
  int get streak => _streak;
  int get bestStreak => _bestStreak;
  int get wordIndex => _wordIndex;
  int get inkIndex => _inkIndex;
  List<int> get buttonOrder => _buttonOrderView;
  List<int> get buttonBgOrder => _buttonBgOrderView;
  int get roundElapsedMs => _roundTimer.elapsedMilliseconds;
  int get totalElapsedMilliseconds => _totalResponseMilliseconds;
  int get totalElapsedSeconds {
    if (_totalResponseMilliseconds <= 0) return 0;
    final seconds = _totalResponseMilliseconds ~/ 1000;
    return seconds < 1 ? 1 : seconds;
  }

  bool get isAppResumed => _isAppResumed;
  bool get isFinishing => _isFinishing;
  bool get isComplete => _isFinishing;
  int get averageResponseMilliseconds =>
      totalRounds == 0 ? 0 : _totalResponseMilliseconds ~/ totalRounds;

  /// Starts a fresh 15-round challenge as the next focus cycle.
  /// Passing [isAppResumed] keeps the round timer aligned with the live app
  /// lifecycle if the app was backgrounded while the result/replay UI was open.
  void restart({bool? isAppResumed}) {
    if (isAppResumed != null) {
      _isAppResumed = isAppResumed;
    }
    _cycle++;
    _roundIndex = 0;
    _correctAnswers = 0;
    _score = 0;
    _streak = 0;
    _bestStreak = 0;
    _totalResponseMilliseconds = 0;
    _lastWordIndex = null;
    _lastInkIndex = null;
    _isFinishing = false;
    _createRound();

    _roundTimer.restart();
    if (!_isAppResumed) {
      _roundTimer.pause();
    }
    notifyListeners();
  }

  /// Returns true only after the final round has been recorded.
  bool chooseInk(int selectedIndex) {
    if (_isFinishing ||
        !_isAppResumed ||
        !_roundTimer.isRunning ||
        selectedIndex < 0 ||
        selectedIndex >= colorCount) {
      return false;
    }

    final expectedIndex = _mode == StroopMode.color ? _inkIndex : _wordIndex;
    _totalResponseMilliseconds += _roundTimer.elapsedMilliseconds;
    if (selectedIndex == expectedIndex) {
      _correctAnswers++;
      _streak++;
      if (_streak > _bestStreak) _bestStreak = _streak;
      // Reward consecutive correct answers with a small streak bonus.
      _score += 10 + (_streak > 1 ? (_streak - 1) * 2 : 0);
    } else {
      _streak = 0;
    }

    return _advanceRound();
  }

  /// Called when the per-round timer expires before the player taps an answer.
  /// Returns true only if that expired round was the final round.
  bool timeoutRound() {
    if (_isFinishing || !_isAppResumed || !_roundTimer.isRunning) {
      return false;
    }

    _totalResponseMilliseconds += roundDurationMs;
    _streak = 0;
    return _advanceRound();
  }

  bool _advanceRound() {
    if (_roundIndex < totalRounds - 1) {
      _roundIndex++;
      _createRound();
      _roundTimer.restart();
      notifyListeners();
      return false;
    }

    _isFinishing = true;
    _roundTimer.pause();
    notifyListeners();
    return true;
  }

  /// Pauses the current round while the application is backgrounded.
  void setAppResumed(bool resumed) {
    if (_isAppResumed == resumed || _isFinishing) return;
    _isAppResumed = resumed;
    if (resumed) {
      _roundTimer.resume();
    } else {
      _roundTimer.pause();
    }
    notifyListeners();
  }

  void _createRound() {
    // Randomly switch between asking for the ink color or the written word.
    _mode = _random.nextBool() ? StroopMode.color : StroopMode.word;

    // Pick a word different from the previous round's word.
    final wordCandidates = List<int>.generate(colorCount, (i) => i)
      ..removeWhere((i) => i == _lastWordIndex);
    _wordIndex = wordCandidates[_random.nextInt(wordCandidates.length)];

    // Pick an ink color different from both the current word and the previous
    // round's ink color.
    final inkCandidates = List<int>.generate(colorCount, (i) => i)
      ..removeWhere((i) => i == _wordIndex || i == _lastInkIndex);
    _inkIndex = inkCandidates[_random.nextInt(inkCandidates.length)];

    _lastWordIndex = _wordIndex;
    _lastInkIndex = _inkIndex;

    // Shuffle button labels every round to prevent muscle-memory tapping.
    _buttonOrder = List<int>.generate(colorCount, (i) => i)..shuffle(_random);
    _buttonOrderView = List<int>.unmodifiable(_buttonOrder);

    // Shuffle button background colors as a derangement so every button's
    // background color differs from its own text label.
    _buttonBgOrder = List<int>.from(_buttonOrder);
    var hasMatch = true;
    while (hasMatch) {
      _buttonBgOrder.shuffle(_random);
      hasMatch = false;
      for (var i = 0; i < colorCount; i++) {
        if (_buttonBgOrder[i] == _buttonOrder[i]) {
          hasMatch = true;
          break;
        }
      }
    }
    _buttonBgOrderView = List<int>.unmodifiable(_buttonBgOrder);
  }

  @override
  void dispose() {
    _roundTimer.pause();
    super.dispose();
  }
}
