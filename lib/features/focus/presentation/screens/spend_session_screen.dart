import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/domain/attention_rules.dart';
import 'package:life_game/core/enums/attention_zone_enum.dart';
import 'package:life_game/core/domain/focus_rules.dart';
import 'package:life_game/core/services/screen_time_tracker.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:life_game/features/focus/presentation/screens/focus_warning_sheet.dart';
import 'package:life_game/features/focus/presentation/screens/focus_sheets.dart';
import 'package:life_game/features/eye_break/presentation/screens/eye_break_overlay.dart';


class SpendSessionScreen extends StatefulWidget {
  const SpendSessionScreen({super.key});

  @override
  State<SpendSessionScreen> createState() => _SpendSessionScreenState();
}

class _SpendSessionScreenState extends State<SpendSessionScreen>
    with WidgetsBindingObserver {
  Timer? _timer;
  // Keep the one-second tick local to the timer and loss widgets.
  final ValueNotifier<int> _elapsedSeconds = ValueNotifier<int>(0);
  bool _ending = false;
  bool _eyeBreakVisible = false;
  bool _finishCommitted = false;
  ActiveSpendSession? _lastKnownSession;
  late final ScreenTimeTracker _screenTimeTracker;
  late final ScreenTimeScope _screenTimeScope;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final focus = context.read<FocusController>();
    final activeSession = focus.activeSpendSession;
    _lastKnownSession = activeSession;
    _screenTimeTracker = context.read<ScreenTimeTracker>();
    _screenTimeScope = _screenTimeTracker.watch(
      isActive: activeSession != null && !activeSession.isPaused,
      onBreakDue: () => unawaited(_runEyeBreak()),
    );
    _refreshElapsed();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _refreshElapsed());

    if (activeSession?.isPaused == true) {
      // A paused Spend session can only be persisted by an interrupted
      // automatic Eye Break (there is no manual pause control). Re-present
      // the break after the first frame instead of silently resuming it.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _screenTimeTracker.requestBreak();
        _screenTimeScope.setActive(true);
      });
    } else {
      unawaited(_setWakelockEnabled(_shouldKeepScreenAwake(activeSession)));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshElapsed();
      final session = context.read<FocusController>().activeSpendSession;
      unawaited(_setWakelockEnabled(_shouldKeepScreenAwake(session)));
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_setWakelockEnabled(false));
    }
  }

  void _refreshElapsed() {
    if (!mounted) return;
    final session = context.read<FocusController>().activeSpendSession;
    if (session == null) {
      _screenTimeScope.setActive(false);
      return;
    }
    _lastKnownSession = session;
    final now = context.read<GuardedClock>().now();
    final elapsed = session.elapsedSeconds(now);
    _screenTimeScope.setActive(!session.isPaused && !_ending && !_eyeBreakVisible);
    if (elapsed != _elapsedSeconds.value) _elapsedSeconds.value = elapsed;
  }

  Future<void> _runEyeBreak() async {
    if (!mounted) {
      _screenTimeTracker.completeBreak();
      return;
    }
    if (_ending || _eyeBreakVisible) {
      _screenTimeTracker.completeBreak();
      return;
    }

    final focus = context.read<FocusController>();
    final sessionAtStart = focus.activeSpendSession;
    final sessionId = sessionAtStart?.id;
    if (sessionId == null) {
      _screenTimeTracker.completeBreak();
      return;
    }

    setState(() => _eyeBreakVisible = true);
    _screenTimeScope.setActive(false);
    var pausedByBreak = false;
    // A session restored as paused represents an Eye Break interrupted by
    // process death. It still needs to complete or skip the break before
    // active-time accounting resumes.
    var shouldResumeAfterBreak = sessionAtStart!.isPaused;
    try {
      pausedByBreak = await focus.pauseSpendSessionIfRunning();
      shouldResumeAfterBreak = shouldResumeAfterBreak || pausedByBreak;
      final latestBeforeOverlay = focus.activeSpendSession;
      if (!pausedByBreak &&
          latestBeforeOverlay != null &&
          latestBeforeOverlay.id == sessionId &&
          !latestBeforeOverlay.isPaused) {
        throw StateError('The Spend session could not be paused for Eye Rest.');
      }
      await _setWakelockEnabled(false);
      if (mounted) {
        await EyeBreakOverlay.show(
          context,
          returnLabel: sessionAtStart.itemName,
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not start the eye-rest break: $error')),
        );
      }
    } finally {
      if (shouldResumeAfterBreak) {
        try {
          await focus.resumeSpendSessionIfPaused(
            expectedSessionId: sessionId,
          );
        } catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('The Spend session remains paused: $error')),
            );
          }
        }
      }
      _screenTimeTracker.completeBreak();
      if (mounted) {
        final latest = focus.activeSpendSession;
        setState(() => _eyeBreakVisible = false);
        _refreshElapsed();
        _screenTimeScope.setActive(
          latest != null && !latest.isPaused && !_ending,
        );
        await _setWakelockEnabled(_shouldKeepScreenAwake(latest));
      }
    }
  }

  Future<bool> _confirmEnd() async {
    final answer = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('End Spend session?'),
        content: const Text('Attention loss is calculated from the actual elapsed time.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep going'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('End session'),
          ),
        ],
      ),
    );
    return answer ?? false;
  }

  Future<void> _finish() async {
    if (_ending) return;
    final messenger = ScaffoldMessenger.of(context);
    final focusController = context.read<FocusController>();
    setState(() => _ending = true);
    _screenTimeScope.setActive(false);
    late final bool confirmed;
    try {
      confirmed = await _confirmEnd();
    } catch (error) {
      if (!mounted) return;
      setState(() => _ending = false);
      _refreshElapsed();
      final activeSession = focusController.activeSpendSession;
      await _setWakelockEnabled(_shouldKeepScreenAwake(activeSession));
      if (messenger.mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Could not open the end-session prompt: $error')),
        );
      }
      return;
    }
    if (!mounted) return;
    if (!confirmed) {
      setState(() => _ending = false);
      _refreshElapsed();
      final activeSession = focusController.activeSpendSession;
      await _setWakelockEnabled(_shouldKeepScreenAwake(activeSession));
      return;
    }
    try {
      final result = await focusController.finishSpend();
      _finishCommitted = true;
      // The Spend ledger is committed. Allow the device to sleep while the
      // advisory warning or a Recover game is shown on top of this route.
      await _setWakelockEnabled(false);
      if (!mounted) return;
      if (result.enteredCritical) {
        await FocusWarningSheet.show(context, result.after.floor());
      }
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted && messenger.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(error.toString())));
      }
      // If persistence succeeded but the advisory sheet could not be shown,
      // the Spend session is already complete and this route must still close.
      if (mounted && _finishCommitted) Navigator.of(context).pop();
    } finally {
      if (mounted) {
        setState(() => _ending = false);
        _refreshElapsed();
        final activeSession = focusController.activeSpendSession;
        await _setWakelockEnabled(_shouldKeepScreenAwake(activeSession));
      }
    }
  }

  bool _shouldKeepScreenAwake(ActiveSpendSession? session) {
    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    final appIsForeground =
        lifecycleState == null || lifecycleState == AppLifecycleState.resumed;
    return session != null &&
        !session.isPaused &&
        !_eyeBreakVisible &&
        !_ending &&
        appIsForeground;
  }

  Future<void> _setWakelockEnabled(bool enabled) async {
    try {
      if (enabled) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (error) {
      // Wakelock is an enhancement; platform failures must not break timing.
      debugPrint('Spend wakelock ${enabled ? 'enable' : 'disable'} failed: $error');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _screenTimeScope.dispose();
    _elapsedSeconds.dispose();
    unawaited(_setWakelockEnabled(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focus = context.watch<FocusController>();
    final activeSession = focus.activeSpendSession;
    // Keep the just-finished session visible underneath the Critical Warning
    // or Recover route until this Spend route is popped.
    final session = activeSession ??
        ((_ending || _finishCommitted) ? _lastKnownSession : null);
    final isLightTheme = Theme.of(context).brightness == Brightness.light;
    final focusMuted = isLightTheme
        ? AppColors.focusMutedLight
        : AppColors.focusMutedDark;
    final focusDanger = isLightTheme
        ? AppColors.focusDangerLight
        : AppColors.focusDangerDark;
    if (session == null) {
      return Scaffold(
        backgroundColor: context.palette.background,
        appBar: AppBar(
          backgroundColor: context.palette.background,
          surfaceTintColor: Colors.transparent,
          title: Text(
            'Spend Focus',
            style: Theme.of(context)
                .appBarTheme
                .titleTextStyle
                ?.copyWith(fontSize: 21),
          ),
        ),
        body: const Center(child: Text('There is no active Spend session.')),
      );
    }

    final strings = AppStrings.instance;
    final currentZoneLabel = switch (AttentionRules.zoneFor(focus.attention)) {
      AttentionZoneEnum.deepFocus => strings.zoneDeepFocus,
      AttentionZoneEnum.sustained => strings.zoneSustained,
      AttentionZoneEnum.fragmented => strings.zoneFragmented,
      AttentionZoneEnum.popcorn => strings.zonePopcorn,
      AttentionZoneEnum.critical => strings.zoneCritical,
    };
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        backgroundColor: context.palette.background,
        surfaceTintColor: Colors.transparent,
        title: Text(
          session.itemName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context)
              .appBarTheme
              .titleTextStyle
              ?.copyWith(fontSize: 21),
        ),
      ),
      body: AppContentWidth(
        maxWidth: 480,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // V11.4 uses a 220px editorial timer ring on the 375px layout.
              // Keep that diameter on phones, while shrinking only when the
              // available content width cannot safely contain it.
              final ringSize = math.min(
                220.0,
                math.max(120.0, constraints.maxWidth - AppSizes.s32),
              ).toDouble();

              return Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        AppSizes.s16,
                        0,
                        AppSizes.s16,
                        AppSizes.s16,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FocusPanel(
                            padding: EdgeInsets.all(AppSizes.s16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Attention',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(fontWeight: FontWeight.w500),
                                      ),
                                    ),
                                    Flexible(
                                      child: Text(
                                        '$currentZoneLabel Focus · ${focus.displayedAttention}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.end,
                                        textDirection: TextDirection.ltr,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: focusMuted,
                                              fontSize: 13,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                                AppSizes.gapH8,
                                _SpendAttentionBar(value: focus.attention),
                              ],
                            ),
                          ),
                          AppSizes.gapH16,
                          Center(
                            child: _SpendTimerRing(
                              elapsedSeconds: _elapsedSeconds,
                              targetSeconds: session.targetSeconds,
                              ringSize: ringSize,
                              isLightTheme: isLightTheme,
                              mutedColor: focusMuted,
                            ),
                          ),
                          AppSizes.gapH16,
                          _SpendEstimatedLoss(
                            elapsedSeconds: _elapsedSeconds,
                            lossPer10Min: session.lossPer10Min,
                            dangerColor: focusDanger,
                          ),
                          AppSizes.gapH12,
                          Text(
                            '${session.lossPer10Min}% per 10 minutes · Calculated from actual time and applied when the session ends.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(fontSize: 13, color: focusMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSizes.s16,
                      AppSizes.s8,
                      AppSizes.s16,
                      AppSizes.s16,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: AppFocusPrimaryButton(
                        label: 'End session',
                        loading: _ending,
                        onPressed: _ending || _eyeBreakVisible || focus.isBusy
                            ? null
                            : _finish,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}


/// Four-band visual used by the V11.4 Spend-session frame. The low band
/// visually groups Popcorn and Critical; the live zone label above still uses
/// the five-zone AttentionRules model without changing any thresholds.
class _SpendAttentionBar extends StatelessWidget {
  const _SpendAttentionBar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final attention = AttentionRules.clamp(value);

    return SizedBox(
      height: AppSizes.scale(20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final marker = (constraints.maxWidth *
                  (1 - attention / EconomyConfig.maxAttention))
              .clamp(0.0, constraints.maxWidth)
              .toDouble();

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                top: AppSizes.scale(6),
                bottom: AppSizes.scale(6),
                child: Row(
                  textDirection: TextDirection.rtl,
                  children: [
                    Expanded(
                      flex: 40,
                      child: _SpendAttentionSegment(color: palette.zonePopcorn),
                    ),
                    SizedBox(width: AppSizes.scale(3)),
                    Expanded(
                      flex: 20,
                      child: _SpendAttentionSegment(
                        color: palette.zoneFragmented,
                      ),
                    ),
                    SizedBox(width: AppSizes.scale(3)),
                    Expanded(
                      flex: 20,
                      child: _SpendAttentionSegment(
                        color: palette.zoneSustained,
                      ),
                    ),
                    SizedBox(width: AppSizes.scale(3)),
                    Expanded(
                      flex: 20,
                      child: _SpendAttentionSegment(
                        color: palette.zoneDeepFocus,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: marker - AppSizes.scale(1.5),
                top: 0,
                height: AppSizes.scale(18),
                child: Container(
                  width: AppSizes.scale(3),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.light
                        ? AppColors.focusSpendMarkerLight
                        : AppColors.focusSpendMarkerDark,
                    borderRadius: BorderRadius.circular(AppSizes.radiusBar),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

String _formatSpendDuration(int seconds) {
  final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
  final remainder = (seconds % 60).toString().padLeft(2, '0');
  return '$minutes:$remainder';
}

class _SpendTimerRing extends StatelessWidget {
  const _SpendTimerRing({
    required this.elapsedSeconds,
    required this.targetSeconds,
    required this.ringSize,
    required this.isLightTheme,
    required this.mutedColor,
  });

  final ValueListenable<int> elapsedSeconds;
  final int targetSeconds;
  final double ringSize;
  final bool isLightTheme;
  final Color mutedColor;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: elapsedSeconds,
      builder: (context, elapsed, child) {
        final progress = targetSeconds <= 0
            ? 0.0
            : (elapsed / targetSeconds).clamp(0.0, 1.0).toDouble();

        return SizedBox.square(
          dimension: ringSize,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _SpendRingPainter(
                  progress: progress,
                  isLightTheme: isLightTheme,
                ),
              ),
              Center(
                child: SizedBox.square(
                  dimension: math
                      .max(0.0, ringSize - AppSizes.scale(20))
                      .toDouble(),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: isLightTheme
                          ? AppColors.focusSpendRingCenterLight
                          : AppColors.focusSpendRingCenterDark,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatSpendDuration(elapsed),
                            textDirection: TextDirection.ltr,
                            style: Theme.of(context)
                                .textTheme
                                .headlineLarge
                                ?.copyWith(
                                  fontSize: 44,
                                  color: isLightTheme
                                      ? AppColors.focusPanelLightForeground
                                      : AppColors.focusPanelDarkForeground,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          Text(
                            'of ${_formatSpendDuration(targetSeconds)}',
                            textDirection: TextDirection.ltr,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: mutedColor,
                                  fontSize: 13,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SpendEstimatedLoss extends StatelessWidget {
  const _SpendEstimatedLoss({
    required this.elapsedSeconds,
    required this.lossPer10Min,
    required this.dangerColor,
  });

  final ValueListenable<int> elapsedSeconds;
  final int lossPer10Min;
  final Color dangerColor;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: elapsedSeconds,
      builder: (context, elapsed, child) {
        final loss = FocusRules.spendLoss(
          lossPer10Min: lossPer10Min,
          durationSeconds: elapsed,
        );
        final lossLabel = loss.toStringAsFixed(
          loss == loss.roundToDouble() ? 0 : 1,
        );

        return FocusPanel(
          padding: EdgeInsets.all(AppSizes.s16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Estimated loss at finish',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w500),
                ),
              ),
              Text(
                '−$lossLabel',
                textDirection: TextDirection.ltr,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(
                      color: dangerColor,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SpendRingPainter extends CustomPainter {
  const _SpendRingPainter({
    required this.progress,
    required this.isLightTheme,
  });

  final double progress;
  final bool isLightTheme;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 10.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth) / 2;
    if (radius <= 0) return;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = isLightTheme
          ? AppColors.focusSpendRingTrackLight
          : AppColors.focusSpendRingTrackDark;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2, false, track);

    final boundedProgress = progress.clamp(0.0, 1.0).toDouble();
    final progressPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt
      ..color = isLightTheme
          ? AppColors.focusSpendRingProgressLight
          : AppColors.focusSpendRingProgressDark;
    if (boundedProgress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * boundedProgress,
        false,
        progressPaint,
      );
    }

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = isLightTheme
          ? AppColors.focusSpendRingBorderLight
          : AppColors.focusSpendRingBorderDark;
    canvas.drawCircle(center, (size.shortestSide - 1) / 2, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _SpendRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isLightTheme != isLightTheme;
}

class _SpendAttentionSegment extends StatelessWidget {
  const _SpendAttentionSegment({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppSizes.scale(99)),
    child: ColoredBox(color: color),
  );
}