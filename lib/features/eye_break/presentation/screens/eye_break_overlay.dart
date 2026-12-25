import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/services/overlay_queue.dart';
import 'package:life_game/core/services/wakelock_service.dart';
import 'package:life_game/core/widgets/app_focus_action_buttons.dart';
import 'package:life_game/features/eye_break/presentation/timing/eye_break_countdown.dart';

/// Full-screen rest overlay presented on the root navigator.
/// The user may skip after ten seconds; otherwise Continue is enabled after
/// the complete thirty-second rest period.
class EyeBreakOverlay extends StatefulWidget {
  const EyeBreakOverlay({
    required this.returnLabel,
    this.onPresented,
    this.wakelockService,
    super.key,
  });

  final String returnLabel;
  final VoidCallback? onPresented;

  /// Optional override used by lifecycle tests. Production routes use the
  /// process-wide coordinator so all session screens share the same owners.
  final WakelockService? wakelockService;

  static Future<bool?> show(
    BuildContext context, {
    required String returnLabel,
    VoidCallback? onPresented,
    WakelockService? wakelockService,
  }) {
    final queue = context.read<OverlayQueue>();
    return queue.enqueue<bool>(() {
      if (!context.mounted) return Future<bool?>.value(null);
      return showGeneralDialog<bool>(
        context: context,
        useRootNavigator: true,
        barrierDismissible: false,
        barrierLabel: 'Eye rest',
        barrierColor: AppColors.black,
        transitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (dialogContext, animation, secondaryAnimation) =>
            EyeBreakOverlay(
              returnLabel: returnLabel,
              onPresented: onPresented,
              wakelockService: wakelockService,
            ),
        transitionBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.985, end: 1).animate(curved),
              child: child,
            ),
          );
        },
      );
    }, priority: true);
  }

  @override
  State<EyeBreakOverlay> createState() => _EyeBreakOverlayState();
}

class _EyeBreakOverlayState extends State<EyeBreakOverlay>
    with WidgetsBindingObserver {
  late final EyeBreakCountdown _countdown;
  Timer? _timer;
  int _elapsedSeconds = 0;
  bool _allowPop = false;
  bool _completionFeedbackPlayed = false;
  final Object _wakelockOwnerToken = Object();

  WakelockService get _wakelockService =>
      widget.wakelockService ?? WakelockService.instance;

  bool get _isAppResumed {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  Future<void> _setWakelockEnabled(bool enabled) => _wakelockService
      .setOwnerEnabled(_wakelockOwnerToken, enabled: enabled && !_allowPop);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _countdown = EyeBreakCountdown();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onPresented?.call();
    });
    unawaited(_setWakelockEnabled(_isAppResumed));
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle == null || lifecycle == AppLifecycleState.resumed) {
      _countdown.resume();
      _startCountdownTimer();
    }
  }

  void _startCountdownTimer() {
    _timer ??= Timer.periodic(
      const Duration(milliseconds: 250),
      _refreshCountdown,
    );
  }

  void _stopCountdownTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    unawaited(_setWakelockEnabled(state == AppLifecycleState.resumed));
    if (state == AppLifecycleState.resumed && !_allowPop) {
      _syncElapsed();
      if (_elapsedSeconds < EconomyConfig.eyeBreakDurationSeconds) {
        _countdown.resume();
        _startCountdownTimer();
      }
    } else {
      _countdown.pause();
      _stopCountdownTimer();
    }
  }

  void _close(bool completed) {
    if (_allowPop) return;
    _countdown.pause();
    _stopCountdownTimer();
    setState(() => _allowPop = true);

    unawaited(_setWakelockEnabled(false));

    // PopScope must rebuild with canPop=true before the route is popped.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(completed);
    });
  }

  void _refreshCountdown(Timer timer) => _syncElapsed();

  void _syncElapsed() {
    if (!mounted) return;

    final elapsed = _countdown.elapsed.inSeconds
        .clamp(0, EconomyConfig.eyeBreakDurationSeconds)
        .toInt();
    if (elapsed != _elapsedSeconds) {
      setState(() => _elapsedSeconds = elapsed);
    }
    if (elapsed >= EconomyConfig.eyeBreakDurationSeconds) {
      _countdown.pause();
      _stopCountdownTimer();
      if (!_completionFeedbackPlayed) {
        _completionFeedbackPlayed = true;
        unawaited(HapticFeedback.mediumImpact());
        unawaited(SystemSound.play(SystemSoundType.click));
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopCountdownTimer();
    _countdown.dispose();
    unawaited(_setWakelockEnabled(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final panelBackground = isLight
        ? AppColors.eyeBreakRingCenterLight
        : AppColors.skillSessionRingCenter;
    final panelForeground = isLight
        ? AppColors.focusPanelLightForeground
        : AppColors.focusPanelDarkForeground;
    final mutedForeground = isLight
        ? AppColors.focusMutedLight
        : AppColors.focusMutedDark;
    final accent = isLight
        ? AppColors.eyeBreakRingProgressLight
        : AppColors.skillSessionRingProgress;
    final statusBackground = isLight
        ? AppColors.lightChipSelectedBackground
        : AppColors.darkChipSelectedBackground;
    final statusForeground = isLight
        ? AppColors.lightChipSelectedText
        : AppColors.darkChipSelectedText;
    final ringTrack = isLight
        ? AppColors.eyeBreakRingTrackLight
        : AppColors.skillSessionRingTrack;
    final ringRim = isLight
        ? AppColors.eyeBreakRingBorderLight
        : AppColors.skillSessionRingBorder;
    final remaining = (EconomyConfig.eyeBreakDurationSeconds - _elapsedSeconds)
        .clamp(0, EconomyConfig.eyeBreakDurationSeconds)
        .toInt();
    final canSkip = _elapsedSeconds >= EconomyConfig.eyeBreakSkipAfterSeconds;
    final restCompleted = remaining == 0;
    // The reference ring represents the remaining rest time, matching the
    // countdown label (for example, 21 seconds remaining = 70% of the ring).
    final progress = (remaining / EconomyConfig.eyeBreakDurationSeconds)
        .clamp(0.0, 1.0)
        .toDouble();

    return PopScope<bool>(
      canPop: _allowPop,
      child: Scaffold(
        backgroundColor: palette.background,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: ColoredBox(color: palette.background),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: AppSizes.scale(250),
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (bounds) => const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.black, Colors.black, Colors.transparent],
                      stops: [0, 0.45, 1],
                    ).createShader(bounds),
                    child: Image.asset(
                      AppAssets.coverEye,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, viewport) {
                  final horizontalPadding = AppSizes.s16;
                  final availableRingWidth = math
                      .max(0.0, viewport.maxWidth - (horizontalPadding * 2))
                      .toDouble();
                  final textScale = MediaQuery.textScalerOf(context).scale(1);
                  final compactViewport = viewport.maxHeight < 700;
                  final preferredRingSize = textScale >= 1.8
                      ? AppSizes.scale(132)
                      : textScale >= 1.5 || compactViewport
                      ? AppSizes.scale(156)
                      : AppSizes.scale(200);
                  final ringSize = math
                      .min(preferredRingSize, availableRingWidth)
                      .toDouble();
                  final ringStroke = AppSizes.scale(10);

                  final headerHeight = AppSizes.scale(23);

                  return Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: headerHeight,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: palette.outline,
                                width: AppSizes.borderWidth,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.symmetric(
                            horizontal: horizontalPadding,
                            vertical: AppSizes.s16,
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: math
                                  .max(
                                    0.0,
                                    viewport.maxHeight -
                                        headerHeight -
                                        AppSizes.buttonHeight -
                                        AppSizes.s24 -
                                        AppSizes.s32,
                                  )
                                  .toDouble(),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: ringSize,
                                  height: ringSize,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      DecoratedBox(
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: ringRim,
                                            width: AppSizes.borderWidth,
                                          ),
                                        ),
                                      ),
                                      Center(
                                        child: SizedBox(
                                          width: math.max(
                                            0.0,
                                            ringSize - (ringStroke * 2),
                                          ),
                                          height: math.max(
                                            0.0,
                                            ringSize - (ringStroke * 2),
                                          ),
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: panelBackground,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ),
                                      ),
                                      CircularProgressIndicator(
                                        value: progress,
                                        strokeWidth: ringStroke,
                                        backgroundColor: ringTrack,
                                        color: accent,
                                      ),
                                      Center(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                '$remaining',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .displaySmall
                                                    ?.copyWith(
                                                      color: panelForeground,
                                                      fontSize: AppSizes.font(
                                                        48,
                                                        min: 44,
                                                        max: 52,
                                                      ),
                                                      fontWeight: FontWeight.w700,
                                                      height: 1,
                                                    ),
                                              ),
                                              Text(
                                                'seconds',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall
                                                    ?.copyWith(
                                                      color: mutedForeground,
                                                      fontSize: AppSizes.font(
                                                        13,
                                                        min: 12,
                                                        max: 14,
                                                      ),
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(
                                  height: textScale >= 1.5 || compactViewport
                                      ? AppSizes.s12
                                      : AppSizes.s24,
                                ),
                                Text(
                                  'Eye Rest Time!',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyLarge
                                      ?.copyWith(
                                        color: panelForeground,
                                        fontSize: AppSizes.font(
                                          24,
                                          min: 22,
                                          max: 26,
                                        ),
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                AppSizes.gapH8,
                                Text(
                                  'Take a break. Look at something 20 feet away for 30 seconds.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: mutedForeground,
                                        fontSize: AppSizes.font(
                                          13,
                                          min: 12,
                                          max: 14,
                                        ),
                                        height: 1.35,
                                      ),
                                ),
                                SizedBox(
                                  height: textScale >= 1.5 || compactViewport
                                      ? AppSizes.s8
                                      : AppSizes.s16,
                                ),
                                Center(
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxWidth: math.max(
                                        0.0,
                                        viewport.maxWidth - (AppSizes.s16 * 2),
                                      ),
                                    ),
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: statusBackground,
                                        borderRadius: BorderRadius.circular(
                                          AppSizes.radiusPill,
                                        ),
                                      ),
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: AppSizes.s10,
                                          vertical: AppSizes.scale(5),
                                        ),
                                        child: Text(
                                          'Timer paused · You will return to ${widget.returnLabel}',
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall
                                              ?.copyWith(
                                                color: statusForeground,
                                                fontSize: AppSizes.font(
                                                  9,
                                                  min: 9,
                                                  max: 10,
                                                ),
                                                fontWeight: FontWeight.w500,
                                                height: 1.3,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          AppSizes.s8,
                          horizontalPadding,
                          AppSizes.s16,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: restCompleted
                              ? AppFocusPrimaryButton(
                                  label: 'Continue',
                                  onPressed: () => _close(true),
                                )
                              : AppFocusSecondaryButton(
                                  label: canSkip
                                      ? 'Skip break'
                                      : 'Skip available after ${EconomyConfig.eyeBreakSkipAfterSeconds} seconds',
                                  onPressed: canSkip
                                      ? () => _close(false)
                                      : null,
                                ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
