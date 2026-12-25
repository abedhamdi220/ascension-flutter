import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:life_game/features/focus/presentation/controllers/stroop_controller.dart';
import 'package:life_game/features/focus/presentation/screens/recover_result_screen.dart';
import 'package:life_game/features/focus/presentation/widgets/recover_replay_dialog.dart';
import 'package:life_game/features/focus/presentation/widgets/stroop_game_widgets.dart';

class StroopScreen extends StatefulWidget {
  const StroopScreen({super.key});

  @override
  State<StroopScreen> createState() => _StroopScreenState();
}

class _StroopScreenState extends State<StroopScreen>
    with WidgetsBindingObserver {
  late final StroopController _game;
  late final FocusController _focusController;
  final ValueNotifier<double> _timeRemaining = ValueNotifier<double>(1.0);
  Timer? _roundTicker;
  bool _isFinishingFlow = false;
  late String _completionOperationKey;

  bool get _isAppCurrentlyResumed {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _game = StroopController(initiallyResumed: _isAppCurrentlyResumed);
    _focusController = context.read<FocusController>();
    _completionOperationKey =
        'recover:stroop:${context.read<IdGenerator>().next()}';
    _startRoundTicker();
  }

  void _startRoundTicker() {
    _roundTicker?.cancel();
    _roundTicker = Timer.periodic(const Duration(milliseconds: 33), (_) {
      if (!mounted ||
          _game.isFinishing ||
          !_game.isAppResumed ||
          _isFinishingFlow) {
        return;
      }
      final remaining = 1.0 - (_game.roundElapsedMs / _game.roundDurationMs);
      if (remaining <= 0) {
        _timeRemaining.value = 0.0;
        final finished = _game.timeoutRound();
        if (finished) {
          _stopRoundTicker();
          unawaited(_finishGame());
        } else {
          _timeRemaining.value = 1.0;
        }
      } else {
        _timeRemaining.value = remaining.clamp(0.0, 1.0);
      }
    });
  }

  void _stopRoundTicker() {
    _roundTicker?.cancel();
    _roundTicker = null;
  }

  void _restartGame() {
    final resumed = _isAppCurrentlyResumed;
    _game.restart(isAppResumed: resumed);
    _timeRemaining.value = 1.0;
    _isFinishingFlow = false;
    _completionOperationKey =
        'recover:stroop:${context.read<IdGenerator>().next()}';
    if (resumed) {
      _startRoundTicker();
    } else {
      _stopRoundTicker();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    _game.setAppResumed(resumed);
    if (resumed && !_game.isFinishing) {
      _startRoundTicker();
    } else {
      _stopRoundTicker();
    }
  }

  void _onChooseColor(int colorIndex) {
    if (_isFinishingFlow) return;
    final finished = _game.chooseInk(colorIndex);
    if (finished) {
      _stopRoundTicker();
      _timeRemaining.value = 0.0;
      unawaited(_finishGame());
    } else {
      _timeRemaining.value = 1.0;
    }
  }

  Future<void> _finishGame() async {
    if (_isFinishingFlow) return;
    _isFinishingFlow = true;
    _stopRoundTicker();

    final completedCycle = _game.cycle;
    try {
      final outcome = await _focusController.finishStroop(
        correctAnswers: _game.correctAnswers,
        totalRounds: _game.totalRounds,
        averageMilliseconds: _game.averageResponseMilliseconds,
        elapsedSeconds: _game.totalElapsedSeconds,
        operationKey: _completionOperationKey,
      );
      if (!mounted) return;
      await RecoverResultScreen.openOutcome(
        context,
        gameName: 'Stroop effect',
        outcome: outcome,
        primaryMetricLabel: 'ACCURACY',
        primaryMetricValue: '${_game.correctAnswers} / ${_game.totalRounds}',
        secondaryMetricLabel: 'Best Streak',
        secondaryMetricValue: '${_game.bestStreak}',
      );

      if (!mounted) return;
      final shouldReplay = await RecoverReplayDialog.show(
        context,
        gameName: 'Stroop effect',
        completedCycle: completedCycle,
        outcome: outcome,
      );

      if (!mounted) return;
      if (shouldReplay) {
        _restartGame();
      } else {
        Navigator.of(context).pop();
      }
    } catch (error) {
      _isFinishingFlow = false;
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Could not finish this result. Your round is still available; retry. $error',
            ),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () => unawaited(_finishGame()),
            ),
          ),
        );
    }
  }

  Color _timerBarColor(double remaining) {
    if (remaining > 0.5) return AppColors.colorFF4CAF50;
    if (remaining > 0.25) return AppColors.colorFFFB8C00;
    return AppColors.colorFFE53935;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopRoundTicker();
    _timeRemaining.dispose();
    _game.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isLightTheme = Theme.of(context).brightness == Brightness.light;
    final backgroundColor = isLightTheme
        ? p.background
        : AppColors.colorFF101216;
    final primaryText = isLightTheme ? p.onSurface : AppColors.colorFFF3F1EC;
    final mutedText = isLightTheme ? p.muted : AppColors.colorFF9EA2AA;
    final trackColor = isLightTheme
        ? AppColors.colorFFDCD5C9
        : AppColors.colorFF23262D;

    return AnimatedBuilder(
      animation: _game,
      builder: (context, _) {
        final isColorRound = _game.isColorRound;
        final wordLabel = defaultStroopColors[_game.wordIndex].label;
        final inkColor = defaultStroopColors[_game.inkIndex].color;
        final promptText = isColorRound
            ? 'What color do you see?'
            : 'What word do you read?';
        final progressText = _game.cycle > 1
            ? 'Round ${_game.cycle} · ${_game.roundNumber} / ${_game.totalRounds}'
            : '${_game.roundNumber} / ${_game.totalRounds}';

        return Scaffold(
          backgroundColor: backgroundColor,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, viewport) {
                final landscapeLayout = viewport.maxWidth > viewport.maxHeight;
                final compactLandscape =
                    landscapeLayout && viewport.maxHeight < 420;
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      compactLandscape ? 6 : 12,
                      16,
                      compactLandscape ? 6 : 18,
                    ),
                    child: SizedBox(
                      height: compactLandscape ? null : viewport.maxHeight - 30,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          StroopScoreHeader(
                            score: _game.score,
                            streak: _game.streak,
                            primaryTextColor: primaryText,
                            mutedTextColor: mutedText,
                            backTooltip: MaterialLocalizations.of(context)
                                .backButtonTooltip,
                            onBack: () => Navigator.of(context).maybePop(),
                          ),
                          SizedBox(height: compactLandscape ? 6 : 12),
                          StroopRoundTimer(
                            valueListenable: _timeRemaining,
                            trackColor: trackColor,
                            colorForRemaining: _timerBarColor,
                          ),
                          if (!compactLandscape) const Spacer(flex: 3),
                          StroopPrompt(
                            text: promptText,
                            animationKey:
                                'prompt_${_game.cycle}_${_game.roundNumber}_${_game.mode.name}',
                            textColor: primaryText,
                          ),
                          SizedBox(height: compactLandscape ? 6 : 22),
                          StroopWordDisplay(
                            word: wordLabel,
                            animationKey:
                                'word_${_game.cycle}_${_game.roundNumber}',
                            inkColor: inkColor,
                            isLightTheme: isLightTheme,
                          ),
                          if (compactLandscape) const SizedBox(height: 6),
                          if (!compactLandscape) const Spacer(flex: 4),
                          StroopAnswerGrid(
                            colors: defaultStroopColors,
                            buttonOrder: _game.buttonOrder,
                            buttonBackgroundOrder: _game.buttonBgOrder,
                            isLightTheme: isLightTheme,
                            enabled:
                                !_game.isFinishing &&
                                _game.isAppResumed &&
                                !_isFinishingFlow,
                            onColorSelected: _onChooseColor,
                            crossAxisCount: landscapeLayout ? 6 : 3,
                          ),
                          SizedBox(height: compactLandscape ? 4 : 16),
                          StroopProgressLabel(
                            text: progressText,
                            textColor: mutedText,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
