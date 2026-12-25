import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/services/screen_time_tracker.dart';
import 'package:life_game/core/widgets/app_bottom_sheet_safe_area.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/features/foundation/presentation/controllers/foundation_controller.dart';
import 'package:life_game/features/profession/presentation/controllers/profession_controller.dart';
import 'package:life_game/core/services/session_service.dart';
import 'package:life_game/core/services/session_notification_service.dart';
import 'package:life_game/features/skills/presentation/widgets/recovery_ready_gate.dart';
import 'package:life_game/features/skills/presentation/widgets/session_result_sheet.dart';

/// Checks whether a skill session was interrupted and asks the user how to
/// handle it. Navigation widgets do not own session-recovery business flow.
class SessionRecoveryCoordinator extends StatefulWidget {
  const SessionRecoveryCoordinator({
    required this.child,
    this.onRecoveryReady,
    super.key,
  });

  final Widget child;
  final Future<void> Function()? onRecoveryReady;

  @override
  State<SessionRecoveryCoordinator> createState() =>
      _SessionRecoveryCoordinatorState();
}

class _SessionRecoveryCoordinatorState
    extends State<SessionRecoveryCoordinator> {
  bool _promptShown = false;
  bool _checking = false;
  final RecoveryReadyGate _readyGate = RecoveryReadyGate();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _checkInterruptedSession(),
    );
  }

  Future<void> _clearRecoveryBreakForSession(String sessionId) async {
    if (!mounted) return;
    try {
      await context.read<ScreenTimeTracker>().clearRecoveryBreak(
        sessionId: sessionId,
      );
    } on ProviderNotFoundException {
      // Tests may mount SessionRecoveryCoordinator without ScreenTimeTracker.
    }
  }

  Future<void> _cancelSessionNotifications(String sessionId) async {
    if (!mounted) return;
    try {
      final notifications = context.read<SessionNotificationService>();
      await Future.wait([
        notifications.cancelSkillCap(sessionId: sessionId),
        notifications.cancelSkillLiveTimer(sessionId: sessionId),
      ]);
    } on ProviderNotFoundException {
      // Recovery tests may mount this coordinator without native notifications.
    }
  }

  Future<void> _checkInterruptedSession() async {
    if (!mounted || _checking) return;

    // The session may already be resolved while the continuation callback
    // failed. Retrying must retry that callback instead of returning early.
    if (_promptShown) {
      _checking = true;
      try {
        await _notifyRecoveryReady();
      } finally {
        _checking = false;
      }
      return;
    }

    _checking = true;
    try {
      final service = context.read<SessionService>();
      final activeSession = service.activeSession;
      if (activeSession == null) {
        _promptShown = true;
        return;
      }

      final skill =
          context.read<FoundationController>().skillById(
            activeSession.skillId,
          ) ??
          context.read<ProfessionController>().skillById(activeSession.skillId);
      if (skill == null) {
        // A pending plan may already have written XP. Never discard it just
        // because its skill record needs repair.
        if (service.hasPendingCompletion) {
          throw StateError('The skill for the pending session is missing.');
        }
        final discarded = await service.discardActiveSessionIfMatches(
          activeSession.id,
        );
        if (!discarded) {
          _showRetryMessage();
          return;
        }
        await _clearRecoveryBreakForSession(activeSession.id);
        await _cancelSessionNotifications(activeSession.id);
        _promptShown = true;
        return;
      }

      final strings = AppStrings.instance;
      final elapsedSeconds = service.elapsedSeconds(activeSession);
      bool shouldOpenResult = service.hasPendingCompletion;
      if (shouldOpenResult) {
        await _cancelSessionNotifications(activeSession.id);
      }
      if (!shouldOpenResult) {
        if (!mounted) return;
        final shouldCount = await showDialog<bool>(
          context: context,
          useRootNavigator: false,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            title: Text(strings.sessionRecoveryTitle),
            content: Text(
              '${strings.sessionRecoveryBody}\n\n'
              '${skill.name} · ${strings.minutesValue(elapsedSeconds)}',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(strings.sessionDiscard),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(strings.sessionCountTime),
              ),
            ],
          ),
        );

        if (!mounted) return;
        if (shouldCount == false) {
          final discarded = await service.discardActiveSessionIfMatches(
            activeSession.id,
          );
          if (!discarded) {
            _showRetryMessage();
            return;
          }
          await _clearRecoveryBreakForSession(activeSession.id);
          await _cancelSessionNotifications(activeSession.id);
          _promptShown = true;
          return;
        }
        if (shouldCount == null) {
          _showRetryMessage();
          return;
        }
        // Freeze at acceptance time. The result-sheet decision and any later
        // retries must not accrue extra time while the user is deciding.
        final paused = await service.pauseActiveSessionIfRunning(
          expectedSessionId: activeSession.id,
          reason: SkillSessionPauseReason.completion,
        );
        final latest = service.activeSession;
        if (latest == null ||
            latest.id != activeSession.id ||
            (!paused && !latest.isPaused)) {
          _showRetryMessage();
          return;
        }
        await _cancelSessionNotifications(activeSession.id);
        shouldOpenResult = true;
      }

      if (!shouldOpenResult || !mounted) return;
      final latestBeforeResult = service.activeSession;
      if (latestBeforeResult == null ||
          latestBeforeResult.id != activeSession.id) {
        _showRetryMessage();
        return;
      }
      await showModalBottomSheet<SessionCompletion>(
        context: context,
        useRootNavigator: false,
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

      if (!mounted) return;
      if (service.activeSession == null) {
        await _clearRecoveryBreakForSession(activeSession.id);
        await _cancelSessionNotifications(activeSession.id);
        _promptShown = true;
      } else {
        _showRetryMessage();
      }
    } catch (_) {
      if (mounted) _showRetryMessage();
    } finally {
      _checking = false;
      if (_promptShown && mounted) {
        _checking = true;
        try {
          await _notifyRecoveryReady();
        } finally {
          _checking = false;
        }
      }
    }
  }

  Future<void> _notifyRecoveryReady() async {
    if (!mounted || _readyGate.isCompleted) return;
    try {
      await _readyGate.notify(widget.onRecoveryReady);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'life game session recovery',
          context: ErrorDescription('while continuing after session recovery'),
        ),
      );
      _showRetryMessage();
    }
  }

  void _showRetryMessage() {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text(
            'The previous session could not be restored yet.',
          ),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: () => _checkInterruptedSession(),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
