import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/domain/focus_rules.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:life_game/features/focus/presentation/controllers/schulte_controller.dart';
import 'package:life_game/features/focus/presentation/screens/recover_result_screen.dart';
import 'package:life_game/features/focus/presentation/widgets/recover_replay_dialog.dart';
import 'package:life_game/features/focus/presentation/widgets/schulte_game_widgets.dart';

class SchulteScreen extends StatefulWidget {
  const SchulteScreen({super.key});

  @override
  State<SchulteScreen> createState() => _SchulteScreenState();
}

class _SchulteScreenState extends State<SchulteScreen>
    with WidgetsBindingObserver {
  late final SchulteController _game;
  late final FocusController _focusController;
  late final PreferencesManager _preferences;
  final ValueNotifier<int> _displayMs = ValueNotifier<int>(0);
  Timer? _displayTicker;
  int? _bestTimeMs;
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
    _game = SchulteController(initiallyResumed: _isAppCurrentlyResumed);
    _focusController = context.read<FocusController>();
    _preferences = context.read<PreferencesManager>();
    _bestTimeMs = _preferences.schulteBestMs;
    _completionOperationKey =
        'recover:schulte:${context.read<IdGenerator>().next()}';
    _startDisplayTicker();
  }

  void _startDisplayTicker() {
    _displayTicker?.cancel();
    _displayTicker = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted || _game.isFinishing || !_game.isAppResumed) return;
      _displayMs.value = _game.elapsedMilliseconds;
    });
  }

  void _stopDisplayTicker() {
    _displayTicker?.cancel();
    _displayTicker = null;
  }

  void _changeGridSize(int size) {
    if (_isFinishingFlow) return;
    _game.setGridSize(size);
    _completionOperationKey =
        'recover:schulte:${context.read<IdGenerator>().next()}';
    _displayMs.value = 0;
    if (_game.isAppResumed) {
      _startDisplayTicker();
    }
  }

  void _restartGame() {
    final resumed = _isAppCurrentlyResumed;
    _game.restart(isAppResumed: resumed);
    _displayMs.value = 0;
    _isFinishingFlow = false;
    _completionOperationKey =
        'recover:schulte:${context.read<IdGenerator>().next()}';
    if (resumed) {
      _startDisplayTicker();
    } else {
      _stopDisplayTicker();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    _game.setAppResumed(resumed);
    if (resumed && !_game.isFinishing) {
      _displayMs.value = _game.elapsedMilliseconds;
      _startDisplayTicker();
    } else {
      _stopDisplayTicker();
    }
  }

  Future<void> _finishGame() async {
    if (_isFinishingFlow) return;
    _isFinishingFlow = true;
    _stopDisplayTicker();

    final elapsedMilliseconds = _game.elapsedMilliseconds;
    _displayMs.value = elapsedMilliseconds;
    final elapsedSeconds = max(1, elapsedMilliseconds ~/ 1000).toInt();
    final isDefaultGrid = _game.gridSize == FocusRules.schulteGridSize;
    final completedCycle = _game.cycle;
    final gameName = isDefaultGrid
        ? 'Schulte table'
        : 'Schulte table (${_game.gridSize}×${_game.gridSize})';

    try {
      final outcome = await _focusController.finishSchulte(
        elapsedSeconds: elapsedSeconds,
        operationKey: _completionOperationKey,
      );

      // Personal-best storage is for the standard 5x5 grid so larger grids
      // do not overwrite the 5x5 record.
      if (isDefaultGrid) {
        final previousBest = _bestTimeMs;
        if (previousBest == null || elapsedMilliseconds < previousBest) {
          final newBest = max(1, elapsedMilliseconds).toInt();
          try {
            await _preferences.setSchulteBestMs(newBest);
            if (mounted) setState(() => _bestTimeMs = newBest);
          } catch (error, stackTrace) {
            FlutterError.reportError(
              FlutterErrorDetails(
                exception: error,
                stack: stackTrace,
                library: 'life game Schulte',
                context: ErrorDescription(
                  'while saving the personal best time',
                ),
              ),
            );
          }
        }
      }

      if (!mounted) return;
      await RecoverResultScreen.openOutcome(
        context,
        gameName: gameName,
        outcome: outcome,
        primaryMetricLabel: 'TIME',
        primaryMetricValue: _formatTime(elapsedMilliseconds),
        secondaryMetricLabel: isDefaultGrid ? 'Best' : 'Grid',
        secondaryMetricValue: isDefaultGrid
            ? (_bestTimeMs == null ? null : _formatTime(_bestTimeMs!))
            : '${_game.gridSize}×${_game.gridSize}',
      );

      if (!mounted) return;
      final shouldReplay = await RecoverReplayDialog.show(
        context,
        gameName: gameName,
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

  String _formatTime(int milliseconds) {
    final duration = Duration(milliseconds: milliseconds);
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String _formatSecondsDecimal(int milliseconds) {
    final safeMs = max(0, milliseconds);
    final seconds = safeMs ~/ 1000;
    final tenths = (safeMs % 1000) ~/ 100;
    return '$seconds.$tenths';
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopDisplayTicker();
    _displayMs.dispose();
    _game.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isLightTheme = Theme.of(context).brightness == Brightness.light;
    final backgroundColor = p.background;
    final cellBackground = isLightTheme ? Colors.white : p.surface;
    final gridBorderColor = isLightTheme ? AppColors.colorFF1F1F1F : p.outline;
    final numberColor = isLightTheme
        ? AppColors.colorFF1A1A1A
        : AppColors.focusSchulteCellDarkForeground;
    final timerColor = isLightTheme ? AppColors.colorFF1A1A1A : p.onSurface;
    final targetColor = isLightTheme ? AppColors.colorFF1A1A1A : p.onSurface;

    return AnimatedBuilder(
      animation: _game,
      builder: (context, _) {
        final gridSize = _game.gridSize;
        final numbers = _game.numbers;
        final targetNumber = _game.nextNumber.clamp(1, _game.cellCount);

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: SchulteGameAppBar(
            backgroundColor: backgroundColor,
            menuColor: isLightTheme ? Colors.white : p.surface,
            timerColor: timerColor,
            outlineColor: isLightTheme
                ? AppColors.colorFF1F1F1F.withValues(alpha: 0.35)
                : p.outline,
            gridSize: gridSize,
            onBack: () => Navigator.of(context).maybePop(),
            onGridSizeSelected: _changeGridSize,
            title: ValueListenableBuilder<int>(
              valueListenable: _displayMs,
              builder: (context, ms, _) => Text(
                _formatSecondsDecimal(ms),
                textDirection: TextDirection.ltr,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: timerColor,
                  fontSize: 22,
                  fontWeight: FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                const horizontalPadding = 8.0;
                final maxBoardWidth = max(
                  0.0,
                  constraints.maxWidth - horizontalPadding * 2,
                ).toDouble();
                final maxBoardHeight = max(
                  0.0,
                  constraints.maxHeight - 130.0,
                ).toDouble();
                final boardSize = min(
                  min(maxBoardWidth, maxBoardHeight),
                  520.0,
                ).toDouble();
                return Column(
                  children: [
                    const Spacer(flex: 3),
                    if (_game.cycle > 1) ...[
                      Text(
                        'Round ${_game.cycle}',
                        textDirection: TextDirection.ltr,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: p.muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                    Text(
                      '$targetNumber',
                      textDirection: TextDirection.ltr,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: targetColor,
                        fontSize: 30,
                        fontWeight: FontWeight.w400,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 28),
                    Center(
                      child: SchulteBoard(
                        gridSize: gridSize,
                        numbers: numbers,
                        size: boardSize,
                        cellBackgroundColor: cellBackground,
                        borderColor: gridBorderColor,
                        numberColor: numberColor,
                        enabled:
                            _game.isAppResumed &&
                            !_game.isFinishing &&
                            !_isFinishingFlow,
                        onNumberSelected: (number) {
                          if (_game.selectNumber(number)) {
                            unawaited(_finishGame());
                          }
                        },
                      ),
                    ),
                    const Spacer(flex: 1),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
