import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/domain/attention_rules.dart';
import 'package:life_game/core/enums/attention_zone_enum.dart';
import 'package:life_game/core/services/screen_time_tracker.dart';
import 'package:life_game/core/services/wakelock_service.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:life_game/features/focus/presentation/screens/focus_warning_sheet.dart';
import 'package:life_game/features/focus/presentation/widgets/spend_session_content.dart';
import 'package:life_game/features/focus/presentation/widgets/spend_target_reached_dialog.dart';
import 'package:life_game/features/eye_break/presentation/screens/eye_break_overlay.dart';

enum _SpendTargetState {
  running,
  pausing,
  waitingForRetry,
  awaitingDecision,
  completed,
}

/// Boundary for presenting an Eye Break from a Spend session.
///
/// Production uses [EyeBreakOverlay.show]. Widget tests can inject a controlled
/// presenter to verify Spend pause/resume and retry behavior independently from
/// the root Navigator and the overlay queue implementation.
typedef SpendEyeBreakPresenter = Future<bool?> Function(
  BuildContext context, {
  required String returnLabel,
  required WakelockService wakelockService,
});

class SpendSessionScreen extends StatefulWidget {
  const SpendSessionScreen({
    this.wakelockService,
    this.eyeBreakPresenter,
    this.onEyeBreakError,
    this.onEyeBreakStage,
    super.key,
  });

  /// Optional coordinator override for deterministic tests. Production routes
  /// use the process-wide [WakelockService.instance].
  final WakelockService? wakelockService;

  /// Optional presenter seam. When absent, the production overlay is shown.
  final SpendEyeBreakPresenter? eyeBreakPresenter;

  /// Optional diagnostic hook for callers that need to observe a handled
  /// Eye Break flow failure (for example, telemetry or deterministic tests).
  final void Function(Object error, StackTrace stackTrace)? onEyeBreakError;

  /// Optional lifecycle trace hook used to diagnose an interrupted Eye Break
  /// hand-off without coupling widget tests to platform channels.
  final void Function(String stage)? onEyeBreakStage;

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
  final Object _wakelockOwnerToken = Object();
  _SpendTargetState _targetState = _SpendTargetState.running;
  Timer? _targetRetryTimer;
  Timer? _breakResumeRetryTimer;
  ActiveSpendSession? _lastKnownSession;
  late final ScreenTimeTracker _screenTimeTracker;
  late final ScreenTimeScope _screenTimeScope;

  WakelockService get _wakelockService =>
      widget.wakelockService ?? WakelockService.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final focus = context.read<FocusController>();
    final activeSession = focus.activeSpendSession;
    _lastKnownSession = activeSession;
    _screenTimeTracker = context.read<ScreenTimeTracker>();
    // watch() can synchronously dispatch a restored pending break. Register
    // inactive first so _screenTimeScope is assigned before the callback runs.
    _screenTimeScope = _screenTimeTracker.watch(
      isActive: false,
      onBreakDue: () => unawaited(_runEyeBreak()),
    );
    _screenTimeScope.setActive(
      activeSession != null && !activeSession.isPaused,
    );
    _refreshElapsed();
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _refreshElapsed(),
    );

    final pauseReason = activeSession?.pauseReason;
    if (activeSession?.isPaused == true &&
        (pauseReason == null || pauseReason == SpendPauseReason.eyeBreak)) {
      // Only restore Eye Break when the persisted pause reason indicates an
      // interrupted automatic Eye Break.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _screenTimeTracker.requestBreak(
          origin: EyeBreakRequestOrigin.interruptedSessionRecovery,
        );
        _screenTimeScope.setActive(true);
      });
    } else if (activeSession?.isPaused == true &&
        pauseReason == SpendPauseReason.targetReached) {
      _targetState = _SpendTargetState.awaitingDecision;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(_handleTargetReached());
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
    _screenTimeScope.setActive(
      !session.isPaused && !_ending && !_eyeBreakVisible,
    );
    if (elapsed != _elapsedSeconds.value) _elapsedSeconds.value = elapsed;
    if (session.targetSeconds > 0 &&
        elapsed >= session.targetSeconds &&
        !session.targetReachedAcknowledged &&
        !session.isPaused &&
        !_ending &&
        !_eyeBreakVisible &&
        _targetState == _SpendTargetState.running) {
      _targetState = _SpendTargetState.pausing;
      unawaited(_pauseAndNotifyTargetReached());
    }
  }

  void _scheduleTargetPauseRetry(String expectedSessionId) {
    _targetState = _SpendTargetState.waitingForRetry;
    _targetRetryTimer?.cancel();
    _targetRetryTimer = Timer(const Duration(seconds: 2), () {
      _targetRetryTimer = null;
      if (!mounted) return;
      if (_ending || _eyeBreakVisible) {
        // Avoid leaving the state machine stranded in waitingForRetry with
        // no active timer after Eye Break ends or End Session is cancelled.
        _targetState = _SpendTargetState.running;
        return;
      }
      final focus = context.read<FocusController>();
      final session = focus.activeSpendSession;
      if (session == null ||
          session.id != expectedSessionId ||
          session.isPaused) {
        _targetState =
            session?.id == expectedSessionId &&
                session?.pauseReason == SpendPauseReason.targetReached
            ? _SpendTargetState.awaitingDecision
            : _SpendTargetState.running;
        return;
      }
      final clock = context.read<GuardedClock>();
      if (session.targetReachedAcknowledged ||
          session.targetSeconds <= 0 ||
          session.elapsedSeconds(clock.now()) < session.targetSeconds) {
        _targetState = _SpendTargetState.running;
        return;
      }
      _targetState = _SpendTargetState.pausing;
      unawaited(_pauseAndNotifyTargetReached());
    });
  }

  Future<void> _pauseAndNotifyTargetReached() async {
    if (!mounted) return;
    final focus = context.read<FocusController>();
    final sessionId = focus.activeSpendSession?.id;
    if (sessionId == null) {
      _targetState = _SpendTargetState.running;
      return;
    }
    _screenTimeScope.setActive(false);
    await _setWakelockEnabled(false);
    try {
      final paused = await focus.pauseSpendSessionIfRunning(
        reason: SpendPauseReason.targetReached,
        expectedSessionId: sessionId,
      );
      if (!mounted) return;
      final latest = focus.activeSpendSession;
      final isPausedForTarget =
          latest != null &&
          latest.id == sessionId &&
          latest.isPaused &&
          latest.pauseReason == SpendPauseReason.targetReached;
      if (!paused && !isPausedForTarget) {
        _screenTimeScope.setActive(
          latest != null && !latest.isPaused && !_ending && !_eyeBreakVisible,
        );
        await _setWakelockEnabled(_shouldKeepScreenAwake(latest));
        _scheduleTargetPauseRetry(sessionId);
        return;
      }
      if (!isPausedForTarget) {
        _screenTimeScope.setActive(
          latest != null && !latest.isPaused && !_ending && !_eyeBreakVisible,
        );
        await _setWakelockEnabled(_shouldKeepScreenAwake(latest));
        _scheduleTargetPauseRetry(sessionId);
        return;
      }
      _targetRetryTimer?.cancel();
      _targetRetryTimer = null;
      _targetState = _SpendTargetState.awaitingDecision;
      await _handleTargetReached();
    } catch (error) {
      if (mounted) {
        final latest = focus.activeSpendSession;
        _screenTimeScope.setActive(
          latest != null && !latest.isPaused && !_ending && !_eyeBreakVisible,
        );
        await _setWakelockEnabled(_shouldKeepScreenAwake(latest));
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pause the Spend session: $error')),
        );
        _scheduleTargetPauseRetry(sessionId);
      }
    }
  }

  Future<void> _handleTargetReached() async {
    if (!mounted || _ending) return;
    final focus = context.read<FocusController>();
    final targetSession = focus.activeSpendSession;
    if (targetSession == null ||
        !targetSession.isPaused ||
        targetSession.pauseReason != SpendPauseReason.targetReached) {
      _targetState = _SpendTargetState.running;
      return;
    }
    final expectedSessionId = targetSession.id;
    final shouldFinish = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (_) => const SpendTargetReachedDialog(),
    );
    if (!mounted) return;
    final currentAfterDecision = focus.activeSpendSession;
    if (currentAfterDecision == null ||
        currentAfterDecision.id != expectedSessionId ||
        !currentAfterDecision.isPaused ||
        currentAfterDecision.pauseReason != SpendPauseReason.targetReached) {
      _targetState = _SpendTargetState.running;
      _refreshElapsed();
      return;
    }
    if (shouldFinish == true) {
      _targetState = _SpendTargetState.completed;
      await _finish(
        skipConfirmation: true,
        expectedSessionId: expectedSessionId,
      );
    } else {
      var resumed = false;
      try {
        resumed = await focus.resumeSpendSessionIfPaused(
          expectedSessionId: expectedSessionId,
        );
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not resume Spend session: $error')),
          );
        }
      }
      if (!mounted) return;
      final latest = focus.activeSpendSession;
      final stillPausedForTarget =
          latest != null &&
          latest.isPaused &&
          latest.pauseReason == SpendPauseReason.targetReached;
      if (resumed || !stillPausedForTarget) {
        _targetState = _SpendTargetState.completed;
        _refreshElapsed();
        await _setWakelockEnabled(_shouldKeepScreenAwake(latest));
      } else {
        _targetState = _SpendTargetState.awaitingDecision;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Spend session is still paused. Try resuming or ending it.',
            ),
            action: SnackBarAction(
              label: 'Try again',
              onPressed: () => unawaited(_handleTargetReached()),
            ),
          ),
        );
      }
    }
  }

  void _reportEyeBreakStage(String stage) {
    widget.onEyeBreakStage?.call(stage);
  }

  Future<void> _runEyeBreak() async {
    _reportEyeBreakStage('entered');
    if (!mounted || _ending || _eyeBreakVisible) {
      // A busy or disappearing route has not shown the break. Keep it pending
      // for the next eligible owner instead of acknowledging it as completed.
      _screenTimeTracker.deferPendingBreak();
      return;
    }

    final focus = context.read<FocusController>();
    final sessionAtStart = focus.activeSpendSession;
    final sessionId = sessionAtStart?.id;
    if (sessionId == null) {
      _screenTimeScope.setActive(false);
      _screenTimeTracker.deferPendingBreak();
      return;
    }

    final breakGeneration = _screenTimeTracker.breakGeneration;
    setState(() => _eyeBreakVisible = true);
    _screenTimeScope.setActive(false);
    var pausedByBreak = false;
    var breakCancelled = false;
    // Only resume a pre-paused session when it was paused by an Eye Break
    // (or legacy session without a reason), never when paused by targetReached
    // or manual pause.
    final pauseReasonAtStart = sessionAtStart!.pauseReason;
    var shouldResumeAfterBreak =
        sessionAtStart.isPaused &&
        (pauseReasonAtStart == null ||
            pauseReasonAtStart == SpendPauseReason.eyeBreak);
    var breakShown = false;
    var pauseFailed = false;
    var presentationFailed = false;
    var resumeFailureNotified = false;
    try {
      if (pauseReasonAtStart == SpendPauseReason.targetReached ||
          pauseReasonAtStart == SpendPauseReason.manual) {
        return;
      }
      // Persist the due obligation before the asynchronous pause. If the
      // setting is disabled or the process is killed while pause is in flight,
      // the already-triggered break remains recoverable.
      _reportEyeBreakStage('recovery_persist_started');
      final recoveryPersisted = await _screenTimeTracker
          .markPendingBreakAsInterruptedSessionRecovery(
            sessionId: sessionId,
            kind: 'spend',
          );
      _reportEyeBreakStage(
        recoveryPersisted ? 'recovery_persisted' : 'recovery_persist_failed',
      );
      if (!recoveryPersisted) {
        pauseFailed = true;
        throw StateError(
          'The eye-rest recovery state could not be saved. Spend was not paused.',
        );
      }
      if (!_screenTimeTracker.isBreakCurrent(breakGeneration)) {
        breakCancelled = true;
        return;
      }
      _reportEyeBreakStage('pause_started');
      pausedByBreak = await focus.pauseSpendSessionIfRunning(
        expectedSessionId: sessionId,
      );
      _reportEyeBreakStage(
        pausedByBreak ? 'pause_completed' : 'pause_not_applied',
      );
      shouldResumeAfterBreak = shouldResumeAfterBreak || pausedByBreak;
      final latestBeforeOverlay = focus.activeSpendSession;
      if (latestBeforeOverlay == null || latestBeforeOverlay.id != sessionId) {
        shouldResumeAfterBreak = false;
        return;
      }
      if (latestBeforeOverlay.pauseReason == SpendPauseReason.targetReached ||
          latestBeforeOverlay.pauseReason == SpendPauseReason.manual) {
        shouldResumeAfterBreak = false;
        return;
      }
      if (!pausedByBreak && !latestBeforeOverlay.isPaused) {
        pauseFailed = true;
        throw StateError('The Spend session could not be paused for Eye Rest.');
      }
      // A concurrent pause may have completed while our own pause returned
      // false. Resume only if the resulting state is an Eye-Break pause (or a
      // legacy paused session whose reason was not persisted).
      if (latestBeforeOverlay.isPaused &&
          (latestBeforeOverlay.pauseReason == null ||
              latestBeforeOverlay.pauseReason == SpendPauseReason.eyeBreak)) {
        shouldResumeAfterBreak = true;
      }
      if (!_screenTimeTracker.isBreakCurrent(breakGeneration)) {
        breakCancelled = true;
        return;
      }
      // Wakelock is best-effort and must never delay a user-facing recovery
      // overlay. WakelockService serializes this release with the overlay's
      // subsequent acquire, so the ownership transition remains ordered.
      unawaited(_setWakelockEnabled(false));
      _reportEyeBreakStage('wakelock_release_requested');
      if (mounted && _screenTimeTracker.isBreakCurrent(breakGeneration)) {
        final presenter = widget.eyeBreakPresenter;
        _reportEyeBreakStage('presenter_invoked');
        final overlayResult = presenter == null
            ? await EyeBreakOverlay.show(
                context,
                returnLabel: sessionAtStart.itemName,
                wakelockService: _wakelockService,
              )
            : await presenter(
                context,
                returnLabel: sessionAtStart.itemName,
                wakelockService: _wakelockService,
              );
        _reportEyeBreakStage(
          overlayResult == null
              ? 'presenter_returned_null'
              : 'presenter_returned',
        );
        breakShown = overlayResult != null;
        presentationFailed = overlayResult == null;
      } else {
        breakCancelled = true;
      }
    } catch (error, stackTrace) {
      _reportEyeBreakStage('flow_failed');
      presentationFailed = true;
      widget.onEyeBreakError?.call(error, stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not start the eye-rest break: $error')),
        );
      }
    } finally {
      _reportEyeBreakStage('finally_entered');
      if (shouldResumeAfterBreak) {
        var needsResumeRetry = false;
        try {
          final resumed = await focus.resumeSpendSessionIfPaused(
            expectedSessionId: sessionId,
          );
          if (!resumed) {
            final stillPaused = focus.activeSpendSession;
            final reason = stillPaused?.pauseReason;
            needsResumeRetry =
                stillPaused != null &&
                stillPaused.id == sessionId &&
                stillPaused.isPaused &&
                (reason == null || reason == SpendPauseReason.eyeBreak);
          }
        } catch (error) {
          final stillPaused = focus.activeSpendSession;
          final reason = stillPaused?.pauseReason;
          needsResumeRetry =
              stillPaused != null &&
              stillPaused.id == sessionId &&
              stillPaused.isPaused &&
              (reason == null || reason == SpendPauseReason.eyeBreak);
          if (mounted) {
            resumeFailureNotified = true;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('The Spend session remains paused: $error'),
              ),
            );
          }
        }
        if (needsResumeRetry && mounted) {
          if (!resumeFailureNotified) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Eye Break finished, but Spend is still paused. Retrying resume.',
                ),
              ),
            );
          }
          // Retry only the resume call instead of clearing breakShown and
          // forcing the user through a second EyeBreakOverlay.
          _scheduleBreakResumeRetry(sessionId);
        }
      }
      if (breakShown && _screenTimeTracker.isBreakCurrent(breakGeneration)) {
        _screenTimeTracker.completeBreak();
      } else if (breakCancelled ||
          !_screenTimeTracker.isBreakCurrent(breakGeneration)) {
        // The break was cancelled/replaced while this async flow was waiting.
        // Do not complete or defer a newer request from this stale callback.
      } else if (pauseFailed || presentationFailed) {
        _screenTimeTracker.deferPendingBreak(
          retryDelay: const Duration(seconds: 2),
        );
      } else {
        _screenTimeTracker.deferPendingBreak();
      }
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

  void _scheduleBreakResumeRetry(String expectedSessionId, {int attempt = 1}) {
    if (!mounted || attempt > 5) return;
    _breakResumeRetryTimer?.cancel();
    _breakResumeRetryTimer = Timer(const Duration(seconds: 2), () async {
      _breakResumeRetryTimer = null;
      if (!mounted) return;
      if (_ending || _eyeBreakVisible) {
        _scheduleBreakResumeRetry(expectedSessionId, attempt: attempt);
        return;
      }
      final focus = context.read<FocusController>();
      final current = focus.activeSpendSession;
      final reason = current?.pauseReason;
      if (current == null ||
          current.id != expectedSessionId ||
          !current.isPaused ||
          (reason != null && reason != SpendPauseReason.eyeBreak)) {
        return;
      }
      var resumed = false;
      try {
        resumed = await focus.resumeSpendSessionIfPaused(
          expectedSessionId: expectedSessionId,
        );
      } catch (_) {
        resumed = false;
      }
      if (!mounted) return;
      if (resumed) {
        _refreshElapsed();
        final latest = focus.activeSpendSession;
        _screenTimeScope.setActive(
          latest != null && !latest.isPaused && !_ending && !_eyeBreakVisible,
        );
        await _setWakelockEnabled(_shouldKeepScreenAwake(latest));
        return;
      }
      if (attempt < 5) {
        _scheduleBreakResumeRetry(expectedSessionId, attempt: attempt + 1);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'The Spend session is still paused after Eye Break.',
            ),
            action: SnackBarAction(
              label: 'Resume',
              onPressed: () =>
                  unawaited(_attemptManualBreakResume(expectedSessionId)),
            ),
          ),
        );
      }
    });
  }

  Future<void> _attemptManualBreakResume(String expectedSessionId) async {
    if (!mounted || _ending || _eyeBreakVisible) return;
    final focus = context.read<FocusController>();
    final current = focus.activeSpendSession;
    final reason = current?.pauseReason;
    if (current == null ||
        current.id != expectedSessionId ||
        !current.isPaused ||
        (reason != null && reason != SpendPauseReason.eyeBreak)) {
      return;
    }

    try {
      final resumed = await focus.resumeSpendSessionIfPaused(
        expectedSessionId: expectedSessionId,
      );
      if (!mounted) return;
      final latest = focus.activeSpendSession;
      if (resumed ||
          latest == null ||
          latest.id != expectedSessionId ||
          !latest.isPaused) {
        _breakResumeRetryTimer?.cancel();
        _breakResumeRetryTimer = null;
        _refreshElapsed();
        _screenTimeScope.setActive(
          latest != null && !latest.isPaused && !_ending && !_eyeBreakVisible,
        );
        await _setWakelockEnabled(_shouldKeepScreenAwake(latest));
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Spend is still paused. Please try again.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not resume Spend: $error')));
    }
  }

  Future<bool> _confirmEnd() async {
    final answer = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('End Spend session?'),
        content: const Text(
          'Attention loss is calculated from the actual elapsed time.',
        ),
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

  Future<void> _finish({
    bool skipConfirmation = false,
    String? expectedSessionId,
  }) async {
    if (_ending) return;
    final messenger = ScaffoldMessenger.of(context);
    final focusController = context.read<FocusController>();
    setState(() => _ending = true);
    _screenTimeScope.setActive(false);
    late final bool confirmed;
    try {
      confirmed = skipConfirmation ? true : await _confirmEnd();
    } catch (error) {
      if (!mounted) return;
      setState(() => _ending = false);
      _refreshElapsed();
      final activeSession = focusController.activeSpendSession;
      await _setWakelockEnabled(_shouldKeepScreenAwake(activeSession));
      if (messenger.mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Could not open the end-session prompt: $error'),
          ),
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
    final activeBeforeFinish = focusController.activeSpendSession;
    if (expectedSessionId != null &&
        activeBeforeFinish?.id != expectedSessionId) {
      setState(() => _ending = false);
      _refreshElapsed();
      await _setWakelockEnabled(_shouldKeepScreenAwake(activeBeforeFinish));
      if (messenger.mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'The Spend session changed. No other session was ended.',
            ),
          ),
        );
      }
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

  Future<void> _setWakelockEnabled(bool enabled) =>
      _wakelockService.setOwnerEnabled(_wakelockOwnerToken, enabled: enabled);

  @override
  void dispose() {
    _timer?.cancel();
    _targetRetryTimer?.cancel();
    _breakResumeRetryTimer?.cancel();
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
    final session =
        activeSession ??
        ((_ending || _finishCommitted) ? _lastKnownSession : null);
    final isLightTheme = Theme.of(context).brightness == Brightness.light;
    final focusMuted = isLightTheme
        ? AppColors.textMutedLight
        : AppColors.textMutedDark;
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
            style: Theme.of(context).appBarTheme.titleTextStyle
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
          style: Theme.of(context).appBarTheme.titleTextStyle
              ?.copyWith(fontSize: 21),
        ),
      ),
      body: SpendSessionContent(
        session: session,
        attention: focus.attention,
        displayedAttention: focus.displayedAttention,
        currentZoneLabel: currentZoneLabel,
        elapsedSeconds: _elapsedSeconds,
        isLightTheme: isLightTheme,
        mutedColor: focusMuted,
        dangerColor: focusDanger,
        isEnding: _ending,
        isEyeBreakVisible: _eyeBreakVisible,
        isBusy: focus.isBusy,
        onEndSession: () => unawaited(_finish()),
      ),
    );
  }
}
