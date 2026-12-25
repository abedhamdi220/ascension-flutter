import 'dart:async';

import 'package:life_game/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/widgets/app_bottom_sheet_safe_area.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/domain/skill_curve.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/services/screen_time_tracker.dart';
import 'package:life_game/core/services/session_notification_service.dart';
import 'package:life_game/core/services/session_service.dart';
import 'package:life_game/core/services/wakelock_service.dart';
import 'package:life_game/features/foundation/presentation/controllers/foundation_controller.dart';
import 'package:life_game/features/profession/presentation/controllers/profession_controller.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/features/skills/presentation/widgets/session_result_sheet.dart';
import 'package:life_game/features/skills/presentation/widgets/skill_session_content.dart';
import 'package:life_game/features/eye_break/presentation/screens/eye_break_overlay.dart';
import 'package:life_game/core/constants/app_strings.dart';

class SkillSessionScreen extends StatefulWidget {
  const SkillSessionScreen({
    required this.skillId,
    required this.skillName,
    required this.sessionId,
    this.wakelockService,
    super.key,
  });

  final String skillId;
  final String skillName;
  final String sessionId;
  final WakelockService? wakelockService;

  @override
  State<SkillSessionScreen> createState() => _SkillSessionScreenState();
}

class _SkillSessionScreenState extends State<SkillSessionScreen>
    with WidgetsBindingObserver {
  Timer? _refreshTimer;
  final ValueNotifier<int> _elapsedSeconds = ValueNotifier<int>(0);
  bool _ending = false;
  bool _notificationSyncPending = false;
  bool _allowPop = false;
  bool _eyeRestDialogVisible = false;
  bool _backConfirmationVisible = false;
  late final ScreenTimeTracker _screenTimeTracker;
  late final ScreenTimeScope _screenTimeScope;
  late final SessionService _sessionService;
  late final WakelockService _wakelockService;
  SessionNotificationService? _sessionNotifications;
  bool? _lastPausedState;
  final Object _wakelockOwnerToken = Object();

  @override
  void initState() {
    super.initState();
    _wakelockService = widget.wakelockService ?? WakelockService.instance;
    WidgetsBinding.instance.addObserver(this);
    _sessionService = context.read<SessionService>()
      ..registerSessionScreen(widget.sessionId)
      ..addListener(_onSessionServiceChanged);
    final active = _sessionService.activeSession;
    _lastPausedState = _ownsSession(active) ? active?.isPaused : null;
    _screenTimeTracker = context.read<ScreenTimeTracker>();
    try {
      _sessionNotifications = context.read<SessionNotificationService>();
    } on ProviderNotFoundException {
      _sessionNotifications = null;
    }
    final ownsActiveSession = _ownsSession(active);
    // Register inactive first. watch() may synchronously dispatch a restored
    // pending break; activating only after assignment guarantees that callback
    // can safely use _screenTimeScope during initState.
    _screenTimeScope = _screenTimeTracker.watch(
      isActive: false,
      onBreakDue: () => unawaited(_runEyeRestBreak()),
    );
    final shouldTrackSession =
        active != null && ownsActiveSession && !active.isPaused;
    _screenTimeScope.setActive(shouldTrackSession);
    if (shouldTrackSession && !_eyeRestDialogVisible) {
      unawaited(_setWakelockEnabled(true));
    }
    _refreshElapsed();
    unawaited(_syncSkillCapNotification(active, _sessionService));
    _consumeFinishFlowRequest();
  }

  Future<bool> _runNotificationSync(Iterable<Future<bool>> operations) async {
    try {
      final results = await Future.wait<bool>(operations);
      final succeeded = results.every((result) => result);
      _notificationSyncPending = !succeeded;
      return succeeded;
    } catch (_) {
      _notificationSyncPending = true;
      return false;
    }
  }

  Future<bool> _syncSkillCapNotification(
    ActiveSkillSession? session,
    SessionService service,
  ) async {
    final notifications = _sessionNotifications;
    if (notifications == null) return true;
    if (session == null || !_ownsSession(session) || _ending) {
      return _runNotificationSync([
        notifications.cancelSkillCap(sessionId: widget.sessionId),
        notifications.cancelSkillLiveTimer(sessionId: widget.sessionId),
      ]);
    }
    if (session.isPaused) {
      // Cancel the scheduled cap while paused, but preserve a manual Resume
      // notification. Eye-break pauses are restored by the recovery flow.
      final operations = <Future<bool>>[
        notifications.cancelSkillCap(sessionId: widget.sessionId),
      ];
      if (session.pauseReason != SkillSessionPauseReason.manual) {
        operations.add(
          notifications.cancelSkillLiveTimer(sessionId: widget.sessionId),
        );
      }
      return _runNotificationSync(operations);
    }

    final elapsedSeconds = service.elapsedSeconds(session);
    if (!mounted) return false;
    final capSeconds = EconomyConfig.maxUnfinishedSessionHours * 3600;
    final remaining = capSeconds - elapsedSeconds;
    if (remaining > 0) {
      final effectiveStartWallMs =
          context.read<GuardedClock>().now().toUtc().millisecondsSinceEpoch -
          (elapsedSeconds * 1000);
      return _runNotificationSync([
        notifications.showSkillLiveTimer(
          sessionId: session.id,
          skillName: widget.skillName,
          effectiveStartWallMs: effectiveStartWallMs,
        ),
        notifications.scheduleSkillCap(
          sessionId: session.id,
          delaySeconds: remaining,
          skillName: widget.skillName,
        ),
      ]);
    }

    // The cap may already have fired or be waiting for permission to return.
    // Keep its durable alarm record and hide only the live timer.
    return _runNotificationSync([
      notifications.cancelSkillLiveTimer(sessionId: session.id),
    ]);
  }

  void _onSessionServiceChanged() {
    if (!mounted) return;
    _consumeFinishFlowRequest();
    _refreshElapsed();
    final active = _sessionService.activeSession;
    final shouldRun =
        _ownsSession(active) &&
        !active!.isPaused &&
        !_ending &&
        !_eyeRestDialogVisible;
    _screenTimeScope.setActive(shouldRun);
    _syncRefreshTimer(shouldRun: shouldRun);
    unawaited(_setWakelockEnabled(shouldRun));
    final pausedState = _ownsSession(active) ? active?.isPaused : null;
    if (_lastPausedState != pausedState) {
      setState(() => _lastPausedState = pausedState);
    }
  }

  void _consumeFinishFlowRequest() {
    if (!_sessionService.consumeFinishFlowRequest(widget.sessionId)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_endSession());
    });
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
      final service = context.read<SessionService>();
      final active = service.activeSession;
      if (_notificationSyncPending || _ownsSession(active)) {
        unawaited(_syncSkillCapNotification(active, service));
      }
      if (_ownsSession(active) && !active!.isPaused && !_eyeRestDialogVisible) {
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
    final shouldRun = !session.isPaused && !_ending && !_eyeRestDialogVisible;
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
          .markPendingBreakAsInterruptedSessionRecovery(
            sessionId: sessionId,
            kind: 'skill',
          );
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
        pausedByReminder = await service.pauseActiveSessionIfRunning(
          expectedSessionId: sessionId,
          reason: SkillSessionPauseReason.eyeBreak,
        );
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
        throw StateError(
          'The practice session could not be paused for Eye Rest.',
        );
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
          final resumed = await service.resumeActiveSessionIfPaused(
            expectedSessionId: sessionId,
          );
          if (!resumed) {
            final stillActive = service.activeSession;
            if (stillActive != null &&
                stillActive.id == sessionId &&
                stillActive.isPaused &&
                mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'The session is still paused. Please resume it.',
                  ),
                ),
              );
            }
          }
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
        final stillOwnsSession = _ownsSession(currentAfterBreak);
        setState(() {
          _lastPausedState = stillOwnsSession
              ? currentAfterBreak!.isPaused
              : null;
          _elapsedSeconds.value = stillOwnsSession
              ? service.elapsedSeconds(currentAfterBreak!)
              : 0;
        });
        final shouldResume =
            stillOwnsSession && !currentAfterBreak!.isPaused && !_ending;
        _screenTimeScope.setActive(shouldResume);
        _syncRefreshTimer(shouldRun: shouldResume);
        await _syncSkillCapNotification(currentAfterBreak, service);
        await _setWakelockEnabled(shouldResume);
      }
    }
  }

  Future<void> _setWakelockEnabled(bool enabled) =>
      _wakelockService.setOwnerEnabled(_wakelockOwnerToken, enabled: enabled);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    _screenTimeScope.dispose();
    _elapsedSeconds.dispose();
    _sessionService.removeListener(_onSessionServiceChanged);
    _sessionService.unregisterSessionScreen(widget.sessionId);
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
        throw StateError(
          'This screen no longer owns the active skill session.',
        );
      }
      if (current.isPaused != isPaused) {
        _refreshElapsed();
        return;
      }
      if (isPaused && current.pauseReason != SkillSessionPauseReason.manual) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Complete the pending break or recovery step before resuming.',
            ),
          ),
        );
        return;
      }
      final changed = isPaused
          ? await service.resumeActiveSessionIfPaused(
              expectedSessionId: current.id,
            )
          : await service.pauseActiveSessionIfRunning(
              expectedSessionId: current.id,
              reason: SkillSessionPauseReason.manual,
            );
      if (!changed) {
        _refreshElapsed();
        return;
      }
      await _setWakelockEnabled(isPaused);
      final active = service.activeSession;
      final shouldResume =
          active != null &&
          _ownsSession(active) &&
          !active.isPaused &&
          !_ending &&
          !_eyeRestDialogVisible;
      _screenTimeScope.setActive(shouldResume);
      _syncRefreshTimer(shouldRun: shouldResume);
      await _syncSkillCapNotification(active, service);
      if (active != null && _ownsSession(active) && active.isPaused) {
        final notifications = _sessionNotifications;
        if (notifications != null) {
          final shown = await _runNotificationSync([
            notifications.showPausedSession(
              kind: 'skill_live',
              sessionId: active.id,
              title: 'Practice paused: ${widget.skillName}',
              body: 'Your skill practice is paused. Resume when you are ready.',
            ),
          ]);
          if (!shown && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'The session is paused, but its notification could not be updated.',
                ),
              ),
            );
          }
        }
      }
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
          SnackBar(content: Text(AppStrings.instance.sessionError)),
        );
      }
    }
  }

  Future<void> _endSession() async {
    if (_ending || _eyeRestDialogVisible) return;
    final messenger = ScaffoldMessenger.of(context);
    final service = context.read<SessionService>();
    final sessionBeforeFinish = service.activeSession;
    if (sessionBeforeFinish == null || !_ownsSession(sessionBeforeFinish)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.instance.sessionError)),
        );
      }
      return;
    }
    if (sessionBeforeFinish.pauseReason == SkillSessionPauseReason.eyeBreak &&
        _screenTimeTracker.isBreakPending) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Complete the pending eye break before finishing.'),
        ),
      );
      return;
    }
    setState(() => _ending = true);
    _screenTimeScope.setActive(false);
    _syncRefreshTimer(shouldRun: false);
    final skillNotifications = _sessionNotifications;
    if (skillNotifications != null) {
      await _runNotificationSync([
        skillNotifications.cancelSkillCap(sessionId: sessionBeforeFinish.id),
        skillNotifications.cancelSkillLiveTimer(
          sessionId: sessionBeforeFinish.id,
        ),
      ]);
    }

    final sessionId = sessionBeforeFinish.id;
    var pausedByFinishFlow = false;
    SessionCompletion? result;

    try {
      // Freeze active time before the user chooses the session weight. Without
      // this, time spent reading the result sheet would incorrectly earn XP.
      if (!sessionBeforeFinish.isPaused) {
        pausedByFinishFlow = await service.pauseActiveSessionIfRunning(
          expectedSessionId: sessionId,
          reason: SkillSessionPauseReason.completion,
        );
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
      final latestBeforeResult = service.activeSession;
      if (latestBeforeResult == null ||
          latestBeforeResult.id != sessionId ||
          latestBeforeResult.skillId != widget.skillId) {
        if (messenger.mounted) {
          messenger.showSnackBar(
            const SnackBar(content: Text('The active session has changed.')),
          );
        }
        return;
      }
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
          SnackBar(content: Text(AppStrings.instance.sessionError)),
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
            final resumed = await service.resumeActiveSessionIfPaused(
              expectedSessionId: sessionId,
            );
            if (resumed) {
              await _setWakelockEnabled(true);
            } else {
              final latestAfterResume = service.activeSession;
              if (latestAfterResume != null &&
                  latestAfterResume.id == sessionId &&
                  latestAfterResume.isPaused &&
                  messenger.mounted) {
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text(
                      'The session remains paused. Resume it to continue.',
                    ),
                  ),
                );
              }
            }
          } catch (_) {
            if (messenger.mounted) {
              messenger.showSnackBar(
                const SnackBar(
                  content: Text(
                    'The session remains paused. Resume it to continue.',
                  ),
                ),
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
        final shouldResumeTimer =
            latest != null &&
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
          title: Text(strings.sessionTitle),
          content: Text(strings.sessionBackConfirmation),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(strings.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(strings.sessionEnd),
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
    final eyeBreakEveryMinutes = context
        .read<PreferencesManager>()
        .eyeBreakEveryMinutes;
    // The local one-second clock remains the sole owner of timer rebuilds.
    final sessionService = context.read<SessionService>();
    final active = sessionService.activeSession;
    final foundationController = context.read<FoundationController>();
    final professionController = context.read<ProfessionController>();
    final skill =
        foundationController.skillById(widget.skillId) ??
        professionController.skillById(widget.skillId);
    if (active == null || !_ownsSession(active) || skill == null) {
      return Scaffold(
        backgroundColor: context.palette.background,
        appBar: AppBar(
          backgroundColor: context.palette.background,
          surfaceTintColor: Colors.transparent,
          title: Text(strings.sessionTitle),
        ),
        body: Center(child: Text(strings.sessionNoActive)),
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
        body: SkillSessionContent(
          skillXp: skillXp,
          level: level,
          currentLevelXp: currentLevelXp,
          xpForNextLevel: xpForNextLevel,
          remainderSeconds: skill.remainderSeconds,
          elapsedSecondsListenable: _elapsedSeconds,
          characterXpBuilder: (elapsedSeconds) =>
              sessionService.previewCharacterXp(active, elapsedSeconds),
          formatTime: _formatTime,
          isPaused: active.isPaused,
          ending: _ending,
          eyeBreakEveryMinutes: eyeBreakEveryMinutes,
          onTogglePause: () => _togglePause(active.isPaused),
          onEndSession: _endSession,
        ),
      ),
    );
  }
}
