import 'dart:async';
import 'dart:math' as math;
import 'package:life_game/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/widgets/app_bottom_sheet_safe_area.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/domain/skill_curve.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/services/screen_time_tracker.dart';
import 'package:life_game/core/services/session_service.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/theme/app_font_sizes.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_progress_bar.dart';
import 'package:life_game/core/widgets/level_ring.dart';
import 'package:life_game/features/foundation/presentation/controllers/foundation_controller.dart';
import 'package:life_game/features/profession/presentation/controllers/profession_controller.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/features/skills/presentation/widgets/session_result_sheet.dart';
import 'package:life_game/features/eye_break/presentation/screens/eye_break_overlay.dart';
import 'package:life_game/core/constants/app_strings.dart';


class SkillSessionScreen extends StatefulWidget {
  const SkillSessionScreen({
    required this.skillId,
    required this.skillName,
    required this.sessionId,
    super.key,
  });

  final String skillId;
  final String skillName;
  final String sessionId;

  @override
  State<SkillSessionScreen> createState() => _SkillSessionScreenState();
}

class _SkillSessionScreenState extends State<SkillSessionScreen>
    with WidgetsBindingObserver {
  Timer? _refreshTimer;
  final ValueNotifier<int> _elapsedSeconds = ValueNotifier<int>(0);
  bool _ending = false;
  bool _allowPop = false;
  bool _eyeRestDialogVisible = false;
  bool _backConfirmationVisible = false;
  late final ScreenTimeTracker _screenTimeTracker;
  late final ScreenTimeScope _screenTimeScope;
  bool? _lastPausedState;
  final Object _wakelockOwnerToken = Object();
  static Object? _wakelockOwner;
  static Future<void> _wakelockMutationTail = Future<void>.value();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final active = context.read<SessionService>().activeSession;
    _lastPausedState = _ownsSession(active) ? active?.isPaused : null;
    _screenTimeTracker = context.read<ScreenTimeTracker>();
    final ownsActiveSession = _ownsSession(active);
    _screenTimeScope = _screenTimeTracker.watch(
      isActive: active != null && ownsActiveSession && !active.isPaused,
      onBreakDue: () => unawaited(_runEyeRestBreak()),
    );
    if (active != null && ownsActiveSession && !active.isPaused) {
      unawaited(_setWakelockEnabled(true));
    }
    _refreshElapsed();
  }

  bool _ownsSession(ActiveSkillSession? session) =>
      session != null &&
      session.id == widget.sessionId &&
      session.skillId == widget.skillId;

  void _syncRefreshTimer({required bool shouldRun}) {
    if (!shouldRun) {
      _refreshTimer?.cancel();
      _refreshTimer = null;
      return;
    }
    if (_refreshTimer?.isActive == true) return;
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _refreshElapsed(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshElapsed();
      final active = context.read<SessionService>().activeSession;
      if (_ownsSession(active) &&
          !active!.isPaused &&
          !_eyeRestDialogVisible) {
        _screenTimeScope.setActive(!_ending);
        unawaited(_setWakelockEnabled(!_ending));
      }
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      // Stop UI refresh and screen-time accumulation while the route is not
      // visible. Session elapsed time remains wall-clock based, so background
      // time continues to count and is refreshed when the app resumes.
      _syncRefreshTimer(shouldRun: false);
      _screenTimeScope.setActive(false);
      unawaited(_setWakelockEnabled(false));
    }
  }

  void _refreshElapsed() {
    if (!mounted) return;
    final service = context.read<SessionService>();
    final session = service.activeSession;
    if (session == null || !_ownsSession(session)) {
      _screenTimeScope.setActive(false);
      _syncRefreshTimer(shouldRun: false);
      unawaited(_setWakelockEnabled(false));
      if (_lastPausedState != null || _elapsedSeconds.value != 0) {
        _elapsedSeconds.value = 0;
        setState(() => _lastPausedState = null);
      }
      return;
    }
    final value = service.elapsedSeconds(session);
    if (value != _elapsedSeconds.value) {
      _elapsedSeconds.value = value;
    }
    final pauseStateChanged = _lastPausedState != session.isPaused;
    if (pauseStateChanged) {
      setState(() => _lastPausedState = session.isPaused);
    }
    final shouldRun =
        !session.isPaused && !_ending && !_eyeRestDialogVisible;
    _screenTimeScope.setActive(shouldRun);
    _syncRefreshTimer(shouldRun: shouldRun);
  }

  Future<void> _runEyeRestBreak() async {
    if (!mounted || _ending || _eyeRestDialogVisible) {
      // The overlay was not shown; preserve the pending break for a safe route.
      _screenTimeTracker.deferPendingBreak();
      return;
    }

    final service = context.read<SessionService>();
    final before = service.activeSession;
    if (before == null || !_ownsSession(before)) {
      _screenTimeScope.setActive(false);
      _syncRefreshTimer(shouldRun: false);
      _screenTimeTracker.deferPendingBreak();
      return;
    }

    final sessionId = before.id;
    final breakGeneration = _screenTimeTracker.breakGeneration;
    final isInterruptedRecovery =
        _screenTimeTracker.breakOrigin ==
        EyeBreakRequestOrigin.interruptedSessionRecovery;
    if (before.isPaused && !isInterruptedRecovery) {
      // A manually paused session is not an Eye Break recovery obligation.
      _screenTimeScope.setActive(false);
      _screenTimeTracker.deferPendingBreak();
      return;
    }
    _eyeRestDialogVisible = true;
    _screenTimeScope.setActive(false);
    var pausedByReminder = false;
    var shouldResumeAfterBreak = before.isPaused && isInterruptedRecovery;
    var breakShown = false;
    var pauseFailed = false;
    var presentationFailed = false;
    var breakCancelled = false;

    try {
      // The reminder has already become due. Persist its recovery marker before
      // awaiting session storage so disabling reminders or process death cannot
      // discard this outstanding break.
      final recoveryPersisted = await _screenTimeTracker
          .markPendingBreakAsInterruptedSessionRecovery();
      if (!recoveryPersisted) {
        pauseFailed = true;
        throw StateError(
          'The eye-rest recovery state could not be saved. The session was not paused.',
        );
      }
      if (!_screenTimeTracker.isBreakCurrent(breakGeneration)) {
        breakCancelled = true;
        return;
      }
      if (!before.isPaused) {
        pausedByReminder = await service.pauseActiveSessionIfRunning();
        shouldResumeAfterBreak = pausedByReminder;
      }
      _syncRefreshTimer(shouldRun: false);
      final latest = service.activeSession;
      if (latest == null ||
          latest.id != sessionId ||
          latest.skillId != widget.skillId) {
        // The owning session ended or changed while the pause request was in
        // flight. Do not display an Eye Break over a different route/session.
        return;
      }
      if (!pausedByReminder && !latest.isPaused) {
        pauseFailed = true;
        throw StateError('The practice session could not be paused for Eye Rest.');
      }
      if (!_screenTimeTracker.isBreakCurrent(breakGeneration)) {
        breakCancelled = true;
        return;
      }

      await _setWakelockEnabled(false);
      if (mounted && _screenTimeTracker.isBreakCurrent(breakGeneration)) {
        final overlayResult = await EyeBreakOverlay.show(
          context,
          returnLabel: widget.skillName,
        );
        breakShown = overlayResult != null;
        presentationFailed = overlayResult == null;
      } else {
        breakCancelled = true;
      }
    } catch (error) {
      presentationFailed = true;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not start the eye-rest break: $error')),
        );
      }
    } finally {
      final current = service.activeSession;
      if (mounted &&
          shouldResumeAfterBreak &&
          current != null &&
          current.id == sessionId &&
          current.skillId == widget.skillId &&
          current.isPaused) {
        try {
          await service.resumeActiveSession();
        } catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('The session is still paused: $error')),
            );
          }
        }
      }

      final currentAfterBreak = service.activeSession;
      _eyeRestDialogVisible = false;
      if (breakShown && _screenTimeTracker.isBreakCurrent(breakGeneration)) {
        _screenTimeTracker.completeBreak();
      } else if (breakCancelled ||
          !_screenTimeTracker.isBreakCurrent(breakGeneration)) {
        // A newer/cancelled break must not be completed by this stale route.
      } else if (pauseFailed || presentationFailed) {
        _screenTimeTracker.deferPendingBreak(
          retryDelay: const Duration(seconds: 2),
        );
      } else {
        _screenTimeTracker.deferPendingBreak();
      }
      if (mounted) {
        setState(() {
          _lastPausedState = currentAfterBreak?.isPaused;
          if (currentAfterBreak != null) {
            _elapsedSeconds.value = service.elapsedSeconds(currentAfterBreak);
          }
        });
        final shouldResume = currentAfterBreak != null &&
            _ownsSession(currentAfterBreak) &&
            !currentAfterBreak.isPaused &&
            !_ending;
        _screenTimeScope.setActive(shouldResume);
        _syncRefreshTimer(shouldRun: shouldResume);
        await _setWakelockEnabled(shouldResume);
      }
    }
  }

  Future<void> _setWakelockEnabled(bool enabled) {
    // Wakelock is process-wide. The owner token prevents a stale route's
    // lifecycle/dispose callback from disabling a newer session's lock.
    if (enabled) {
      _wakelockOwner = _wakelockOwnerToken;
    } else {
      if (_wakelockOwner != _wakelockOwnerToken) {
        return Future<void>.value();
      }
      _wakelockOwner = null;
    }

    final completer = Completer<void>();
    _wakelockMutationTail = _wakelockMutationTail.then((_) async {
      try {
        if (enabled) {
          await WakelockPlus.enable();
        } else {
          await WakelockPlus.disable();
        }
      } catch (error) {
        // Wakelock is an enhancement only; a platform-channel failure must not
        // interrupt timing, pausing, or completion of a practice session.
        debugPrint('Wakelock ${enabled ? 'enable' : 'disable'} failed: $error');
      } finally {
        completer.complete();
      }
    });
    return completer.future;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    _screenTimeScope.dispose();
    _elapsedSeconds.dispose();
    unawaited(_setWakelockEnabled(false));
    super.dispose();
  }

  String _formatTime(int seconds) {
    final safeSeconds = seconds < 0 ? 0 : seconds;
    final minutes = safeSeconds ~/ 60;
    final remainder = safeSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainder.toString().padLeft(2, '0')}';
  }

  Future<void> _togglePause(bool isPaused) async {
    final service = context.read<SessionService>();
    try {
      final current = service.activeSession;
      if (current == null || !_ownsSession(current)) {
        throw StateError('This screen no longer owns the active skill session.');
      }
      if (current.isPaused != isPaused) {
        _refreshElapsed();
        return;
      }
      if (isPaused) {
        await service.resumeActiveSession();
        await _setWakelockEnabled(true);
      } else {
        await service.pauseActiveSession();
        await _setWakelockEnabled(false);
      }
      final active = service.activeSession;
      final shouldResume = active != null &&
          _ownsSession(active) &&
          !active.isPaused &&
          !_ending &&
          !_eyeRestDialogVisible;
      _screenTimeScope.setActive(shouldResume);
      _syncRefreshTimer(shouldRun: shouldResume);
      if (mounted) {
        setState(() {
          _lastPausedState = _ownsSession(active) ? active?.isPaused : null;
          _elapsedSeconds.value = _ownsSession(active)
              ? service.elapsedSeconds(active!)
              : 0;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.instance.stageThreeText('session_error')),
          ),
        );
      }
    }
  }

  Future<void> _endSession() async {
    if (_ending || _eyeRestDialogVisible) return;
    final service = context.read<SessionService>();
    final sessionBeforeFinish = service.activeSession;
    if (sessionBeforeFinish == null || !_ownsSession(sessionBeforeFinish)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.instance.stageThreeText('session_error')),
          ),
        );
      }
      return;
    }
    setState(() => _ending = true);
    _screenTimeScope.setActive(false);
    _syncRefreshTimer(shouldRun: false);

    final sessionId = sessionBeforeFinish.id;
    final messenger = ScaffoldMessenger.of(context);
    var pausedByFinishFlow = false;
    SessionCompletion? result;

    try {
      // Freeze active time before the user chooses the session weight. Without
      // this, time spent reading the result sheet would incorrectly earn XP.
      if (!sessionBeforeFinish.isPaused) {
        pausedByFinishFlow = await service.pauseActiveSessionIfRunning();
        if (pausedByFinishFlow) {
          await _setWakelockEnabled(false);
          final paused = service.activeSession;
          if (mounted) {
            setState(() {
              _lastPausedState = paused?.isPaused;
              if (paused != null) {
                _elapsedSeconds.value = service.elapsedSeconds(paused);
              }
            });
          }
        }
      }

      if (!mounted) return;
      result = await showModalBottomSheet<SessionCompletion>(
        context: context,
        isScrollControlled: true,
        isDismissible: false,
        enableDrag: false,
        useSafeArea: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSizes.radiusSheet),
          ),
        ),
        builder: (_) => AppBottomSheetSafeArea(
          child: SessionResultSheet(sessionService: service),
        ),
      );
    } catch (_) {
      if (mounted && messenger.mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(AppStrings.instance.stageThreeText('session_error'))),
        );
      }
    } finally {
      if (mounted) {
        final current = service.activeSession;
        // If the result flow was aborted before committing, restore only the
        // pause that this flow initiated. Never undo a pre-existing user pause.
        if (result == null &&
            !service.hasPendingCompletion &&
            pausedByFinishFlow &&
            current != null &&
            current.id == sessionId &&
            current.skillId == widget.skillId &&
            current.isPaused) {
          try {
            await service.resumeActiveSession();
            await _setWakelockEnabled(true);
          } catch (_) {
            if (messenger.mounted) {
              messenger.showSnackBar(
                const SnackBar(content: Text('The session remains paused. Resume it to continue.')),
              );
            }
          }
        }

        final latest = service.activeSession;
        setState(() {
          _ending = false;
          _lastPausedState = _ownsSession(latest) ? latest?.isPaused : null;
          _elapsedSeconds.value = _ownsSession(latest)
              ? service.elapsedSeconds(latest!)
              : 0;
        });
        final shouldResumeTimer = latest != null &&
            _ownsSession(latest) &&
            !latest.isPaused &&
            !_eyeRestDialogVisible;
        _screenTimeScope.setActive(shouldResumeTimer);
        _syncRefreshTimer(shouldRun: shouldResumeTimer);
      }
    }

    if (!mounted || result == null) return;
    setState(() => _allowPop = true);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) Navigator.of(context).pop(result);
  }

  Future<void> _handleBack() async {
    if (_ending || _eyeRestDialogVisible || _backConfirmationVisible) return;
    _backConfirmationVisible = true;
    final strings = AppStrings.instance;
    bool? finish;
    try {
      finish = await showDialog<bool>(
        context: context,
        useRootNavigator: false,
        builder: (dialogContext) => AlertDialog(
          title: Text(strings.stageThreeText('session_title')),
          content: Text(strings.stageThreeText('session_back_confirmation')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(strings.stageThreeText('cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(strings.stageThreeText('session_end')),
            ),
          ],
        ),
      );
    } finally {
      _backConfirmationVisible = false;
    }
    if (finish == true && mounted) await _endSession();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final stageThreeText = strings.stageThreeText;
    final eyeBreakEveryMinutes =
        context.read<PreferencesManager>().eyeBreakEveryMinutes;
    // The local one-second clock remains the sole owner of timer rebuilds.
    final sessionService = context.read<SessionService>();
    final active = sessionService.activeSession;
    final foundationController = context.read<FoundationController>();
    final professionController = context.read<ProfessionController>();
    final skill = foundationController.skillById(widget.skillId) ??
        professionController.skillById(widget.skillId);
    if (active == null || !_ownsSession(active) || skill == null) {
      return Scaffold(
        backgroundColor: context.palette.background,
        appBar: AppBar(
          backgroundColor: context.palette.background,
          surfaceTintColor: Colors.transparent,
          title: Text(stageThreeText('session_title')),
        ),
        body: Center(child: Text(stageThreeText('session_no_active'))),
      );
    }

    final skillXp = skill.kind == SkillKindEnum.foundation
        ? foundationController.skillXp(skill.id)
        : professionController.skillXp(skill.id);
    final level = SkillCurve.levelFor(skillXp);
    final currentLevelXp = SkillCurve.currentLevelXp(skillXp);
    final xpForNextLevel = SkillCurve.xpRequiredForNextLevel(skillXp);
    return PopScope<void>(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_handleBack());
      },
      child: Scaffold(
        backgroundColor: context.palette.background,
        appBar: AppBar(
          backgroundColor: context.palette.background,
          surfaceTintColor: Colors.transparent,
          title: Text(widget.skillName),
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, viewportConstraints) {
              final availableRingWidth =
                  (viewportConstraints.maxWidth - AppSizes.s32)
                      .clamp(120.0, 480.0);
              final availableRingHeight =
                  (viewportConstraints.maxHeight * 0.36).clamp(120.0, 320.0);
              final ringSize = math.min(
                AppSizes.sessionRingSize,
                math.min(availableRingWidth, availableRingHeight),
              ).toDouble();

              final isNarrow = viewportConstraints.maxWidth < 360;
              final buttonTextStyle = TextStyle(
                fontFamily: AppFontFamilies.body,
                fontSize: AppSizes.font(12, min: 12, max: 12),
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
              );
              final pauseButton = OutlinedButton(
                onPressed: _ending ? null : () => _togglePause(active.isPaused),
                style: OutlinedButton.styleFrom(
                  minimumSize: Size(0, AppSizes.buttonHeight),
                  backgroundColor: AppColors.skillSessionPauseBackground,
                  foregroundColor: AppColors.skillSessionPauseText,
                  side: const BorderSide(
                    color: AppColors.skillSessionPauseBorder,
                    width: 1,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusButton),
                  ),
                  textStyle: buttonTextStyle,
                  padding: EdgeInsets.symmetric(horizontal: AppSizes.s12),
                ),
                child: Text(
                  stageThreeText(
                    active.isPaused ? 'session_resume' : 'session_pause',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              );
              final endButton = _SessionEndButton(
                label: stageThreeText('session_end'),
                enabled: !_ending,
                onTap: _endSession,
                textStyle: buttonTextStyle,
              );

              return Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        AppSizes.s16,
                        AppSizes.s12,
                        AppSizes.s16,
                        AppSizes.s16,
                      ),
                      child: AppContentWidth(
                        maxWidth: 480,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Current skill level and XP remain live from the controller.
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(AppSizes.s12),
                              decoration: BoxDecoration(
                                color: AppColors.skillSessionCardBackground,
                                borderRadius: BorderRadius.circular(
                                  AppSizes.radiusCard,
                                ),
                                border: Border.all(
                                  color: AppColors.skillSessionCardBorder,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: AppColors.skillSessionScrim,
                                    blurRadius: 18,
                                    offset: Offset(0, 7),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Lv $level · $currentLevelXp / $xpForNextLevel Skill XP',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: AppFontFamilies.body,
                                      fontSize: AppSizes.font(
                                      10,
                                      min: 10,
                                      max: 10,
                                    ),
                                      color: AppColors.skillSessionMuted,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  AppSizes.gapH8,
                                  AppProgressBar(
                                    value: SkillCurve.progressFor(skillXp),
                                    height: 5,
                                    trackColor: AppColors.skillSessionProgressTrack,
                                    gradient: const LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                      colors: [
                                        AppColors.skillSessionProgressStart,
                                        AppColors.skillSessionProgressEnd,
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            AppSizes.gapH12,
                            ValueListenableBuilder<int>(
                              valueListenable: _elapsedSeconds,
                              builder: (context, elapsedSeconds, child) {
                                final combinedSeconds =
                                    skill.remainderSeconds + elapsedSeconds;
                                final remainder = combinedSeconds %
                                    EconomyConfig.secondsPerPoint;
                                final nextPointSeconds = remainder == 0
                                    ? EconomyConfig.secondsPerPoint
                                    : EconomyConfig.secondsPerPoint - remainder;
                                final progress = remainder /
                                    EconomyConfig.secondsPerPoint;
                                final earnedBlocks = combinedSeconds ~/
                                    EconomyConfig.secondsPerPoint;
                                return Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      height: ringSize,
                                      child: Center(
                                        child: LevelRing(
                                          value: progress,
                                          size: ringSize,
                                          strokeWidth: math.min(
                                            AppSizes.ringStroke,
                                            ringSize / 2,
                                          ),
                                          showGlow: false,
                                          color: AppColors.skillSessionRingProgress,
                                          trackColor: AppColors.skillSessionRingTrack,
                                          innerColor: AppColors.skillSessionRingCenter,
                                          innerInset: AppSizes.s20,
                                          borderColor: AppColors.skillSessionRingBorder,
                                          borderWidth: AppSizes.scale(1),
                                          child: Padding(
                                            padding: EdgeInsets.all(AppSizes.s8),
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    _formatTime(elapsedSeconds),
                                                    style: TextStyle(
                                                      fontFamily: AppFontFamilies.body,
                                                      fontSize: AppFontSizes.sessionTimer,
                                                      fontWeight: FontWeight.w700,
                                                      color: AppColors.skillSessionText,
                                                      fontFeatures: const [
                                                        FontFeature.tabularFigures(),
                                                      ],
                                                    ),
                                                  ),
                                                  AppSizes.gapH4,
                                                  Text(
                                                    '${stageThreeText('session_next_point')} ${_formatTime(nextPointSeconds)}',
                                                    textAlign: TextAlign.center,
                                                    style: TextStyle(
                                                      fontFamily: AppFontFamilies.body,
                                                      fontSize: AppSizes.font(10, min: 10, max: 10),
                                                      color: AppColors.skillSessionMuted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    AppSizes.gapH12,
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _SessionMetricCard(
                                            label: stageThreeText('skill_xp'),
                                            value: '+$earnedBlocks',
                                          ),
                                        ),
                                        AppSizes.gapW8,
                                        Expanded(
                                          child: _SessionMetricCard(
                                            label: 'Character XP',
                                            value: '+${sessionService.previewCharacterXp(active, elapsedSeconds)}',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                );
                              },
                            ),
                            AppSizes.gapH12,
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: AppSizes.s8,
                                vertical: AppSizes.s4,
                              ),
                              child: Text(
                                'Every 10 minutes of active practice = 1 point · Eye break every $eyeBreakEveryMinutes min',
                                textAlign: TextAlign.center,
                                softWrap: true,
                                style: TextStyle(
                                  fontFamily: AppFontFamilies.body,
                                  fontSize: AppSizes.font(
                                    10,
                                    min: 10,
                                    max: 10,
                                  ),
                                  color: AppColors.skillSessionMuted,
                                  height: 1.4,
                                ),
                              ),
                            ),
                            AppSizes.gapH12,
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      AppSizes.s16,
                      AppSizes.s8,
                      AppSizes.s16,
                      AppSizes.s12,
                    ),
                    child: AppContentWidth(
                      maxWidth: 480,
                      child: isNarrow
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                pauseButton,
                                AppSizes.gapH8,
                                endButton,
                              ],
                            )
                          : Row(
                              children: [
                                Expanded(child: pauseButton),
                                AppSizes.gapW8,
                                Expanded(child: endButton),
                              ],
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


class _SessionMetricCard extends StatelessWidget {
  const _SessionMetricCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppSizes.s10),
      decoration: BoxDecoration(
        color: AppColors.skillSessionCardBackground,
        borderRadius: BorderRadius.circular(AppSizes.radiusCard),
        border: Border.all(color: AppColors.skillSessionCardBorder),
        boxShadow: const [
          BoxShadow(
            color: AppColors.skillSessionScrim,
            blurRadius: 18,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppFontFamilies.body,
              fontSize: AppSizes.font(10, min: 10, max: 10),
              color: AppColors.skillSessionMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          AppSizes.gapH4,
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontFamily: AppFontFamilies.body,
                fontSize: AppSizes.font(
                  22,
                  min: 22,
                  max: 22,
                ),
                color: AppColors.skillSessionMetricValue,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionEndButton extends StatelessWidget {
  const _SessionEndButton({
    required this.label,
    required this.enabled,
    required this.onTap,
    required this.textStyle,
  });

  final String label;
  final bool enabled;
  final VoidCallback onTap;
  final TextStyle textStyle;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSizes.radiusButton);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: enabled
                  ? const [
                      AppColors.skillSessionEndStart,
                      AppColors.skillSessionEndEnd,
                    ]
                  : [
                      AppColors.skillSessionEndStart.withValues(alpha: 0.45),
                      AppColors.skillSessionEndEnd.withValues(alpha: 0.45),
                    ],
            ),
            border: Border.all(
              color: AppColors.skillSessionEndBorder.withValues(
                alpha: enabled ? 1 : 0.45,
              ),
            ),
            borderRadius: radius,
            boxShadow: enabled
                ? const [
                    BoxShadow(
                      color: AppColors.skillSessionScrim,
                      blurRadius: 14,
                      offset: Offset(0, 5),
                    ),
                  ]
                : const [],
          ),
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: AppSizes.buttonHeight),
              child: Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSizes.s12),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle.copyWith(
                      color: AppColors.skillSessionEndText.withValues(
                        alpha: enabled ? 1 : 0.55,
                      ),
                    ),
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