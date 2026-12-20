import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:life_game/features/focus/presentation/controllers/stroop_controller.dart';
import 'package:life_game/features/focus/presentation/screens/recover_result_screen.dart';
import 'package:life_game/features/focus/presentation/widgets/recover_replay_dialog.dart';
import 'package:life_game/core/theme/app_colors.dart';

class StroopScreen extends StatefulWidget {
  const StroopScreen({super.key});

  @override
  State<StroopScreen> createState() => _StroopScreenState();
}

class _StroopScreenState extends State<StroopScreen>
    with WidgetsBindingObserver {
  static const List<_StroopColor> _colors = [
    _StroopColor('RED', AppColors.colorFFE53935, Colors.white),
    _StroopColor('GREEN', AppColors.colorFF3FA34D, Colors.white),
    _StroopColor('PURPLE', AppColors.colorFF8E24AA, Colors.white),
    _StroopColor('YELLOW', AppColors.colorFFF6C930, AppColors.colorFF201A0E),
    _StroopColor('ORANGE', AppColors.colorFFFB8C00, Colors.white),
    _StroopColor('BLUE', AppColors.colorFF1E88E5, Colors.white),
  ];

  late final StroopController _game;
  late final FocusController _focusController;
  final ValueNotifier<double> _timeRemaining = ValueNotifier<double>(1.0);
  Timer? _roundTicker;
  bool _isFinishingFlow = false;

  bool get _isAppCurrentlyResumed {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _game = StroopController(
      initiallyResumed: _isAppCurrentlyResumed,
    );
    _focusController = context.read<FocusController>();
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
      final remaining =
          1.0 - (_game.roundElapsedMs / _game.roundDurationMs);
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
      Navigator.of(context).pop();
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
    final backgroundColor =
        isLightTheme ? p.background : AppColors.colorFF101216;
    final primaryText = isLightTheme ? p.onSurface : AppColors.colorFFF3F1EC;
    final mutedText = isLightTheme ? p.muted : AppColors.colorFF9EA2AA;
    final trackColor =
        isLightTheme ? AppColors.colorFFDCD5C9 : AppColors.colorFF23262D;

    return AnimatedBuilder(
      animation: _game,
      builder: (context, _) {
        final isColorRound = _game.isColorRound;
        final wordLabel = _colors[_game.wordIndex].label;
        final inkColor = _colors[_game.inkIndex].color;
        final promptText = isColorRound
            ? 'What color do you see?'
            : 'What word do you read?';
        final progressText = _game.cycle > 1
            ? 'Round ${_game.cycle} · ${_game.roundNumber} / ${_game.totalRounds}'
            : '${_game.roundNumber} / ${_game.totalRounds}';

        return Scaffold(
          backgroundColor: backgroundColor,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Score / Streak bar
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      IconButton(
                        tooltip:
                            MaterialLocalizations.of(context).backButtonTooltip,
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: Icon(
                          Icons.arrow_back,
                          color: primaryText,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'SCORE',
                            style: TextStyle(
                              color: mutedText,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                            ),
                          ),
                          Text(
                            '${_game.score}',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              color: primaryText,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.local_fire_department_rounded,
                            color: AppColors.colorFFF5A623,
                            size: 22,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${_game.streak}',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              color: AppColors.colorFFF5A623,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Smooth per-round countdown bar
                  ValueListenableBuilder<double>(
                    valueListenable: _timeRemaining,
                    builder: (context, remaining, _) {
                      final barColor = _timerBarColor(remaining);
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: SizedBox(
                          height: 5,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ColoredBox(color: trackColor),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: FractionallySizedBox(
                                  widthFactor: remaining,
                                  heightFactor: 1.0,
                                  child: ColoredBox(color: barColor),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  // Center random prompt + glowing color word
                  const Spacer(flex: 3),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 140),
                    child: Text(
                      promptText,
                      key: ValueKey<String>(
                        'prompt_${_game.cycle}_${_game.roundNumber}_${_game.mode.name}',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: primaryText.withValues(alpha: 0.85),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 140),
                    child: FittedBox(
                      key: ValueKey<String>(
                        'word_${_game.cycle}_${_game.roundNumber}',
                      ),
                      fit: BoxFit.scaleDown,
                      child: Text(
                        wordLabel,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          color: inkColor,
                          fontSize: 60,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.8,
                          height: 1.05,
                          shadows: [
                            Shadow(
                              color: inkColor.withValues(
                                alpha: isLightTheme ? 0.35 : 0.65,
                              ),
                              blurRadius: isLightTheme ? 16 : 24,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Spacer(flex: 4),
                  // 3x2 solid glowing color buttons
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.65,
                    ),
                    itemCount: _colors.length,
                    itemBuilder: (context, index) {
                      final labelIndex = _game.buttonOrder[index];
                      final bgIndex = _game.buttonBgOrder[index];
                      final labelItem = _colors[labelIndex];
                      final bgItem = _colors[bgIndex];
                      return _StroopColorButton(
                        label: labelItem.label,
                        color: bgItem.color,
                        textColor: bgItem.textColor,
                        isLightTheme: isLightTheme,
                        enabled: !_game.isFinishing &&
                            _game.isAppResumed &&
                            !_isFinishingFlow,
                        onTap: () => _onChooseColor(labelIndex),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    progressText,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      color: mutedText,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StroopColor {
  const _StroopColor(this.label, this.color, this.textColor);
  final String label;
  final Color color;
  final Color textColor;
}

class _StroopColorButton extends StatelessWidget {
  const _StroopColorButton({
    required this.label,
    required this.color,
    required this.textColor,
    required this.isLightTheme,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final Color color;
  final Color textColor;
  final bool isLightTheme;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: isLightTheme ? 0.30 : 0.45),
            blurRadius: isLightTheme ? 10 : 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: color,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: enabled ? onTap : null,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  label,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}