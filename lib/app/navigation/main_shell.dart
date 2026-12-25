import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:life_game/app/navigation/main_shell_route_observer.dart';
import 'package:life_game/app/navigation/widgets/shell_navigation_bar.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/app_label_mappers.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/domain/focus_rules.dart';
import 'package:life_game/core/services/eye_break_notification_service.dart';
import 'package:life_game/core/services/home_widget_service.dart';
import 'package:life_game/core/services/notification_tap_event.dart';
import 'package:life_game/core/services/session_notification_payload.dart';
import 'package:life_game/core/services/session_service.dart';
import 'package:life_game/core/services/session_notification_service.dart';
import 'package:life_game/core/services/overlay_queue.dart';
import 'package:life_game/core/services/screen_time_tracker.dart';
import 'package:life_game/features/business/presentation/screens/business_screen.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:life_game/features/foundation/presentation/controllers/foundation_controller.dart';
import 'package:life_game/features/profession/presentation/controllers/profession_controller.dart';
import 'package:life_game/features/eye_break/presentation/screens/eye_break_overlay.dart';
import 'package:life_game/features/focus/presentation/focus_navigation.dart';
import 'package:life_game/features/plan/presentation/controllers/plan_controller.dart';
import 'package:life_game/features/foundation/presentation/screens/foundation_screen.dart';
import 'package:life_game/features/home/presentation/controllers/home_controller.dart';
import 'package:life_game/features/home/presentation/screens/home_screen.dart';
import 'package:life_game/features/plan/presentation/screens/plan_screen.dart';
import 'package:life_game/features/profession/presentation/screens/profession_picker_screen.dart';
import 'package:life_game/features/profile/presentation/screens/profile_screen.dart';
import 'package:life_game/features/report/presentation/controllers/report_controller.dart';
import 'package:life_game/features/report/presentation/screens/daily_report_screen.dart';
import 'package:life_game/features/skills/presentation/widgets/session_recovery_coordinator.dart';
import 'package:life_game/features/skills/presentation/screens/skill_session_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({required this.onReplayOnboarding, super.key});

  final Future<void> Function() onReplayOnboarding;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  final _contentNavigatorKey = GlobalKey<NavigatorState>();
  final _pageController = PageController();
  final _selectedIndex = ValueNotifier<int>(0);
  final _subrouteOpen = ValueNotifier<bool>(false);
  final _hideNavigation = ValueNotifier<bool>(false);
  bool _routeStateUpdateScheduled = false;
  bool _pendingSubrouteOpen = false;
  bool _pendingHideNavigation = false;
  late final _routeObserver = MainShellRouteObserver(
    onRouteStateChanged: _handleRouteStateChanged,
  );

  final List<Widget?> _pageCache = List<Widget?>.filled(5, null);
  bool _sessionRecoveryReady = false;
  bool _sessionNotificationReconcileRunning = false;
  bool _reportCheckRunning = false;
  bool _reportRouteOpen = false;
  bool _resumeRefreshPending = false;
  bool _resumeRefreshRunning = false;
  Timer? _dayBoundaryTimer;
  Timer? _decayTimer;
  HomeWidgetService? _homeWidgetService;
  EyeBreakNotificationService? _notificationService;
  ScreenTimeTracker? _screenTimeTracker;
  final List<NotificationTapEvent> _pendingNotificationTaps = [];
  final Set<String> _queuedNotificationTapIds = {};
  final Set<String> _handledNotificationTapIds = {};
  final Set<String> _openingNotificationSessions = {};
  bool _notificationTapHandling = false;
  FocusController? _widgetFocusController;
  HomeController? _widgetHomeController;
  StreamSubscription<HomeWidgetAction>? _widgetActionSubscription;
  bool _widgetActionHandling = false;

  void _handleRouteStateChanged(bool hasSubroute, bool shouldHideNavigation) {
    if (!mounted) return;
    _pendingSubrouteOpen = hasSubroute;
    _pendingHideNavigation = shouldHideNavigation;

    final phase = SchedulerBinding.instance.schedulerPhase;
    final mustDefer =
        phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks ||
        phase == SchedulerPhase.transientCallbacks;

    if (mustDefer) {
      if (_routeStateUpdateScheduled) return;
      _routeStateUpdateScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _routeStateUpdateScheduled = false;
        if (!mounted) return;
        _applyRouteState(_pendingSubrouteOpen, _pendingHideNavigation);
      });
      return;
    }

    _applyRouteState(hasSubroute, shouldHideNavigation);
  }

  void _applyRouteState(bool hasSubroute, bool shouldHideNavigation) {
    if (_subrouteOpen.value != hasSubroute) {
      _subrouteOpen.value = hasSubroute;
    }
    if (_hideNavigation.value != shouldHideNavigation) {
      _hideNavigation.value = shouldHideNavigation;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _setupWidgetAndNotifications();
    });
  }

  void _setupWidgetAndNotifications() {
    final prefs = context.read<PreferencesManager>();
    final notifications = context.read<EyeBreakNotificationService>();
    _notificationService = notifications;
    notifications.setOnNotificationTap(_handleNotificationTap);
    // Session notification reconciliation is deferred until the recovery
    // coordinator has resolved whether persisted sessions are resumed/discarded.
    unawaited(() async {
      final pendingTaps = await notifications.peekPendingNotificationTaps();
      if (!mounted) return;
      for (final event in pendingTaps) {
        _enqueueNotificationTap(event);
      }
    }());
    // ScreenTimeTracker is a lazy provider. Eagerly creating it during MainShell
    // setup restores a persisted Android break_due on cold start, even before
    // the user enters one of the work screens that normally owns a scope.
    final tracker = context.read<ScreenTimeTracker>();
    _screenTimeTracker = tracker;
    tracker.longRestResetCount.addListener(_onLongRestReset);
    unawaited(notifications.setEnabled(prefs.eyeBreakEnabled));
    // POST_NOTIFICATIONS is app-wide, not owned by Eye Break. Request it when
    // any notification feature is enabled so session reminders still work
    // when the user has disabled Eye Break.
    final hasEnabledNotifications =
        prefs.eyeBreakEnabled ||
        prefs.spendSessionNotificationsEnabled ||
        prefs.chessSessionNotificationsEnabled ||
        prefs.skillSessionNotificationsEnabled;
    if (hasEnabledNotifications) {
      unawaited(notifications.requestPermission());
    }
    final service = context.read<HomeWidgetService>();
    _homeWidgetService = service;
    _widgetFocusController = context.read<FocusController>()
      ..addListener(_onFocusControllerChanged);
    _widgetHomeController = context.read<HomeController>()
      ..addListener(_pushWidgetSnapshot);
    _widgetActionSubscription = service.actions.listen((_) {
      if (!mounted) return;
      unawaited(_handlePendingWidgetAction());
    });
    _pushWidgetSnapshot();
    unawaited(() async {
      await service.loadInitialAction();
      if (mounted) await _handlePendingWidgetAction();
    }());
  }

  Future<bool> _reconcileSessionNotifications() async {
    if (!mounted || _sessionNotificationReconcileRunning) return false;
    _sessionNotificationReconcileRunning = true;
    try {
      return await _performSessionNotificationReconciliation();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'life game notification reconciliation',
        ),
      );
      return false;
    } finally {
      _sessionNotificationReconcileRunning = false;
    }
  }

  Future<bool> _performSessionNotificationReconciliation() async {
    if (!mounted) return false;
    final clock = context.read<GuardedClock>();
    final preferences = context.read<PreferencesManager>();
    final notificationService = context.read<SessionNotificationService>();
    // Synchronize Flutter preferences to native storage before rebuilding
    // alarms. The native boot receiver uses this store while Flutter is stopped.
    final nativePreferencesSynced = await Future.wait<bool>([
      notificationService.setFeatureEnabled(
        feature: SessionNotificationFeature.spend,
        enabled: preferences.spendSessionNotificationsEnabled,
        restore: false,
      ),
      notificationService.setFeatureEnabled(
        feature: SessionNotificationFeature.chess,
        enabled: preferences.chessSessionNotificationsEnabled,
        restore: false,
      ),
      notificationService.setFeatureEnabled(
        feature: SessionNotificationFeature.skill,
        enabled: preferences.skillSessionNotificationsEnabled,
        restore: false,
      ),
    ]);
    if (nativePreferencesSynced.any((saved) => !saved)) {
      debugPrint(
        'One or more session notification preferences could not sync to Android; reconciliation will retry later.',
      );
      return false;
    }
    if (!mounted) return false;
    final focusController = context.read<FocusController>();
    if (!focusController.isBusy) {
      try {
        await focusController.recoverPendingChessCompletion();
        await focusController.recoverPendingBrainGameCompletion();
      } catch (error) {
        debugPrint(
          'Pending Focus completion recovery failed; will retry later: $error',
        );
      }
    }
    if (!mounted) return false;
    final sessionService = context.read<SessionService>();
    final spendSession = focusController.activeSpendSession;
    final chessSession = focusController.activeChessSession;
    final skillSession = sessionService.activeSession;
    final now = clock.now();
    final nowWallMs = now.toUtc().millisecondsSinceEpoch;

    String? spendSessionId;
    String? spendPausedSessionId;
    var spendResumeAsContinue = false;
    String? spendTargetSessionId;
    int? spendTargetDelaySeconds;
    int? spendTargetHeadsUpDelaySeconds;
    String? spendItemName;
    int? spendCapDelaySeconds;
    int? spendCapHeadsUpDelaySeconds;
    int? spendLiveWhenWallMs;
    var spendLiveCountDown = false;
    if (spendSession != null) {
      spendItemName = spendSession.itemName;
      final elapsed = spendSession.elapsedSeconds(now);
      final targetRemaining = spendSession.remainingSeconds(now);
      final capRemaining = EconomyConfig.maxSpendSessionSeconds - elapsed;
      final targetDecisionPending =
          !spendSession.targetReachedAcknowledged &&
          (!spendSession.isPaused ||
              spendSession.pauseReason == SpendPauseReason.targetReached);
      final targetBeforeCap = targetRemaining < capRemaining;
      if (targetDecisionPending && targetBeforeCap) {
        spendTargetSessionId = spendSession.id;
        spendTargetDelaySeconds = targetRemaining;
      }

      if (spendSession.isPaused) {
        final hardCapCompletion =
            spendSession.pauseReason == SpendPauseReason.targetReached &&
            elapsed >= EconomyConfig.maxSpendSessionSeconds;
        final canResumeFromNotification =
            spendSession.pauseReason == SpendPauseReason.manual ||
            (spendSession.pauseReason == SpendPauseReason.targetReached &&
                !hardCapCompletion);
        if (canResumeFromNotification) {
          spendPausedSessionId = spendSession.id;
          spendResumeAsContinue =
              spendSession.pauseReason == SpendPauseReason.targetReached;
        }
        // A target configured at the hard cap is represented by the cap
        // notification (there is intentionally no separate target alarm).
        // Keep its due record during reconciliation while the completion
        // decision is pending, including when notification permission was
        // unavailable at the moment the timer reached zero. Do not restore a
        // paused live-timer action because the hard cap cannot be resumed.
        if (hardCapCompletion) {
          spendSessionId = spendSession.id;
          spendCapDelaySeconds = 0;
        }
      } else {
        spendSessionId = spendSession.id;
        spendCapDelaySeconds = capRemaining > 0 ? capRemaining : 0;
        // Spend accounting is capped. Do not warn about a target that cannot
        // be reached before the session cap stops counting additional time.
        if (targetDecisionPending &&
            targetBeforeCap &&
            targetRemaining > EconomyConfig.spendTargetHeadsUpSeconds) {
          spendTargetHeadsUpDelaySeconds =
              targetRemaining - EconomyConfig.spendTargetHeadsUpSeconds;
        }
        if (capRemaining > EconomyConfig.sessionCapHeadsUpSeconds) {
          spendCapHeadsUpDelaySeconds =
              capRemaining - EconomyConfig.sessionCapHeadsUpSeconds;
        }
        if (elapsed < EconomyConfig.maxSpendSessionSeconds) {
          spendLiveCountDown =
              !spendSession.targetReachedAcknowledged && targetRemaining > 0;
          spendLiveWhenWallMs = spendLiveCountDown
              ? nowWallMs + (targetRemaining * 1000)
              : nowWallMs - (elapsed * 1000);
        }
      }
    }

    String? chessSessionId;
    String? chessPausedSessionId;
    int? chessCheckInDelaySeconds;
    int? chessCapDelaySeconds;
    int? chessCapHeadsUpDelaySeconds;
    int? chessLiveWhenWallMs;
    if (chessSession != null) {
      final elapsed = chessSession.elapsedSeconds(now);
      if (chessSession.isPaused) {
        chessPausedSessionId = chessSession.id;
      } else {
        chessSessionId = chessSession.id;
        final checkInRemaining = EconomyConfig.chessCheckInSeconds - elapsed;
        // Send null once the one-shot check-in threshold has passed so
        // reconciliation does not recreate an expired alarm with delay 0.
        chessCheckInDelaySeconds = checkInRemaining > 0
            ? checkInRemaining
            : null;
        final capRemaining = EconomyConfig.maxChessSessionSeconds - elapsed;
        chessCapDelaySeconds = capRemaining > 0 ? capRemaining : 0;
        if (capRemaining > EconomyConfig.sessionCapHeadsUpSeconds) {
          chessCapHeadsUpDelaySeconds =
              capRemaining - EconomyConfig.sessionCapHeadsUpSeconds;
        }
        if (elapsed < EconomyConfig.maxChessSessionSeconds) {
          chessLiveWhenWallMs = chessSession.effectiveStartWallMs;
        }
      }
    }

    String? skillSessionId;
    String? skillPausedSessionId;
    int? skillCapDelaySeconds;
    int? skillCapHeadsUpDelaySeconds;
    String? skillName;
    int? skillLiveWhenWallMs;
    if (skillSession != null && skillSession.completionPlan == null) {
      final skill =
          context.read<FoundationController>().skillById(
            skillSession.skillId,
          ) ??
          context.read<ProfessionController>().skillById(skillSession.skillId);
      skillName = skill?.name ?? 'Skill practice';
      if (skillSession.isPaused) {
        if (skillSession.pauseReason == SkillSessionPauseReason.manual) {
          skillPausedSessionId = skillSession.id;
        }
      } else {
        skillSessionId = skillSession.id;
        final elapsed = sessionService.elapsedSeconds(skillSession);
        final skillCapSeconds = EconomyConfig.maxUnfinishedSessionHours * 3600;
        final capRemaining = skillCapSeconds - elapsed;
        skillCapDelaySeconds = capRemaining > 0 ? capRemaining : 0;
        if (capRemaining > EconomyConfig.sessionCapHeadsUpSeconds) {
          skillCapHeadsUpDelaySeconds =
              capRemaining - EconomyConfig.sessionCapHeadsUpSeconds;
        }
        if (elapsed < skillCapSeconds) {
          skillLiveWhenWallMs =
              skillSession.startedAt + (skillSession.pausedSeconds * 1000);
        }
      }
    }

    final nativeReconciled = await notificationService.reconcileActiveSessions(
      spendSessionId: spendSessionId,
      spendPausedSessionId: spendPausedSessionId,
      spendResumeAsContinue: spendResumeAsContinue,
      spendTargetSessionId: spendTargetSessionId,
      spendTargetDelaySeconds: spendTargetDelaySeconds,
      spendTargetHeadsUpDelaySeconds: spendTargetHeadsUpDelaySeconds,
      spendItemName: spendItemName,
      spendCapDelaySeconds: spendCapDelaySeconds,
      spendCapHeadsUpDelaySeconds: spendCapHeadsUpDelaySeconds,
      spendLiveWhenWallMs: spendLiveWhenWallMs,
      spendLiveCountDown: spendLiveCountDown,
      chessSessionId: chessSessionId,
      chessPausedSessionId: chessPausedSessionId,
      chessCheckInDelaySeconds: chessCheckInDelaySeconds,
      chessCapDelaySeconds: chessCapDelaySeconds,
      chessCapHeadsUpDelaySeconds: chessCapHeadsUpDelaySeconds,
      chessLiveWhenWallMs: chessLiveWhenWallMs,
      skillSessionId: skillSessionId,
      skillPausedSessionId: skillPausedSessionId,
      skillCapDelaySeconds: skillCapDelaySeconds,
      skillCapHeadsUpDelaySeconds: skillCapHeadsUpDelaySeconds,
      skillName: skillName,
      skillLiveWhenWallMs: skillLiveWhenWallMs,
    );
    if (!nativeReconciled) return false;

    // Native full-state reconciliation can finish cleanup left pending by a
    // Chess completion receipt. Retry the receipt now that cancellation has
    // been repaired; the operation key and frozen ledger make this idempotent.
    if (!focusController.isBusy) {
      try {
        await focusController.recoverPendingChessCompletion();
        await focusController.recoverPendingBrainGameCompletion();
      } catch (error) {
        debugPrint(
          'Focus completion receipt remains pending after native reconciliation: $error',
        );
        return false;
      }
    } else {
      return false;
    }

    focusController.markNotificationSyncReconciled();
    return true;
  }

  void _onFocusControllerChanged() {
    _pushWidgetSnapshot();
    final focus = _widgetFocusController;
    if (!mounted ||
        !_sessionRecoveryReady ||
        _sessionNotificationReconcileRunning ||
        focus == null ||
        focus.isBusy ||
        !focus.notificationSyncPending) {
      return;
    }
    unawaited(_reconcileSessionNotifications());
  }

  void _pushWidgetSnapshot() {
    final service = _homeWidgetService;
    final focus = _widgetFocusController;
    final home = _widgetHomeController;
    if (service == null || focus == null || home == null) return;
    final strings = AppStrings.instance;
    final zone = AppLabelMappers.zoneName(strings, home.attentionZone);
    final rank = AppLabelMappers.dayTierName(strings, home.dailyTier);
    unawaited(
      service.updateSnapshot(
        attentionPercent: focus.displayedAttention,
        attentionZone: zone,
        dailyRank: rank,
      ),
    );
  }

  Future<void> _handlePendingWidgetAction() async {
    if (!mounted ||
        !_sessionRecoveryReady ||
        _reportRouteOpen ||
        _reportCheckRunning ||
        _widgetActionHandling) {
      return;
    }
    final service = _homeWidgetService;
    if (service == null || service.pendingAction == null) return;

    _widgetActionHandling = true;
    try {
      while (mounted &&
          _sessionRecoveryReady &&
          !_reportRouteOpen &&
          !_reportCheckRunning &&
          service.pendingAction != null) {
        final navContext = _contentNavigatorKey.currentContext;
        if (navContext == null || !navContext.mounted) break;

        final entry = service.peekPendingEntry();
        if (entry == null) break;
        Future<bool>? acknowledgement;
        void onPresented() {
          // Start the durable ACK as soon as Navigator accepts the requested
          // sheet/route. Do not wait for a long Spend or Recover flow to close;
          // otherwise a process kill during the flow would replay the action.
          acknowledgement ??= service.ackAction(entry);
        }

        try {
          if (entry.action == HomeWidgetAction.spend) {
            await FocusNavigation.openSpend(
              navContext,
              onPresented: onPresented,
            );
          } else {
            await FocusNavigation.openRecover(
              navContext,
              onPresented: onPresented,
            );
          }
        } catch (error, stackTrace) {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: stackTrace,
              library: 'life game widget actions',
              context: ErrorDescription('while opening a widget action'),
            ),
          );
        }
        final pendingAcknowledgement = acknowledgement;
        if (pendingAcknowledgement == null) break;
        final acked = await pendingAcknowledgement;
        if (!acked) break;
      }
    } finally {
      _widgetActionHandling = false;
    }
  }

  void _onLongRestReset() {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Eye break timer reset after your rest.'),
          duration: Duration(seconds: 3),
        ),
      );
  }

  void _handleNotificationTap(NotificationTapEvent event) {
    _enqueueNotificationTap(event);
  }

  void _enqueueNotificationTap(NotificationTapEvent event) {
    if (!mounted || event.id.isEmpty || event.payload.isEmpty) return;
    if (_handledNotificationTapIds.contains(event.id)) {
      // The action already ran, but its native ACK may have failed. If the
      // durable queue replays this event, retry only the ACK, never the action.
      final notifications = _notificationService;
      if (notifications != null) {
        unawaited(notifications.acknowledgeNotificationTap(event.id));
      }
      return;
    }
    if (!_queuedNotificationTapIds.add(event.id)) return;
    _pendingNotificationTaps.add(event);
    unawaited(_drainNotificationTaps());
  }

  Future<void> _drainNotificationTaps() async {
    if (!mounted ||
        !_sessionRecoveryReady ||
        _reportRouteOpen ||
        _reportCheckRunning ||
        _notificationTapHandling) {
      return;
    }

    _notificationTapHandling = true;
    try {
      while (mounted &&
          _sessionRecoveryReady &&
          !_reportRouteOpen &&
          !_reportCheckRunning &&
          _pendingNotificationTaps.isNotEmpty) {
        final event = _pendingNotificationTaps.first;
        bool handled;
        try {
          handled = await _routeNotificationPayload(event.payload);
        } catch (error, stackTrace) {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: stackTrace,
              library: 'life game notification routing',
              context: ErrorDescription(
                'while handling notification tap ${event.id}',
              ),
            ),
          );
          break;
        }
        if (!handled || !mounted) break;

        _pendingNotificationTaps.removeAt(0);
        _queuedNotificationTapIds.remove(event.id);
        _handledNotificationTapIds.add(event.id);
        final notifications = _notificationService;
        if (notifications != null) {
          // An ACK failure leaves the native durable event for the next cold
          // start; the in-memory handled set prevents duplicate routing now.
          await notifications.acknowledgeNotificationTap(event.id);
        }
      }
    } finally {
      _notificationTapHandling = false;
    }
  }

  Future<bool> _launchTrackedNotificationRoute({
    required String sessionId,
    required Future<void> Function(void Function() onPresented) launch,
  }) async {
    final presented = Completer<void>();
    final route = launch(() {
      if (!presented.isCompleted) presented.complete();
    });
    unawaited(_releaseNotificationRoute(route, sessionId));
    try {
      await presented.future.timeout(const Duration(seconds: 4));
      return true;
    } on TimeoutException {
      _openingNotificationSessions.remove(sessionId);
      return false;
    }
  }

  Future<void> _releaseNotificationRoute(
    Future<void> route,
    String sessionId,
  ) async {
    try {
      await route;
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'life game notification routing',
          context: ErrorDescription('while closing session route $sessionId'),
        ),
      );
    } finally {
      _openingNotificationSessions.remove(sessionId);
    }
  }

  void _showNotificationActionMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _executeSessionNotificationAction(
    SessionNotificationPayload notification,
  ) async {
    if (!mounted) return true;
    final action = notification.action;
    if (action == null || action == 'open') return true;

    final focus = context.read<FocusController>();
    final sessions = context.read<SessionService>();
    final notifications = context.read<SessionNotificationService>();
    final clock = context.read<GuardedClock>();

    try {
      switch (notification.type) {
        case 'spend_session':
          final active = focus.activeSpendSession;
          if (active == null || active.id != notification.sessionId) {
            return true; // Stale notification; acknowledge without touching another run.
          }
          switch (action) {
            case 'pause':
              final paused = await focus.pauseSpendSessionIfRunning(
                reason: SpendPauseReason.manual,
                expectedSessionId: active.id,
              );
              final current = focus.activeSpendSession;
              if (!paused && (current == null || current.id != active.id)) {
                return true;
              }
              if (!paused && !current!.isPaused) return false;
              if (!paused && current!.pauseReason != SpendPauseReason.manual) {
                return true;
              }
              final shown = await notifications.showPausedSession(
                kind: 'spend_live',
                sessionId: active.id,
                title: 'Spend paused: ${active.itemName}',
                body:
                    'Your Spend session is paused. Resume when you are ready.',
                resumeLabel: 'Resume',
              );
              if (!shown && !await _reconcileSessionNotifications()) {
                return false;
              }
              _showNotificationActionMessage('Spend session paused.');
              return true;
            case 'resume':
              if (active.isPaused &&
                  active.pauseReason != SpendPauseReason.manual &&
                  active.pauseReason != SpendPauseReason.targetReached) {
                return true;
              }
              final spendElapsed = active.elapsedSeconds(clock.now());
              if (spendElapsed >= EconomyConfig.maxSpendSessionSeconds) {
                _showNotificationActionMessage(
                  'The Spend session limit has been reached. Finish the session to save it.',
                );
                return true;
              }
              // The Spend target alert can arrive while the process is dead,
              // before the screen has persisted targetReached as a pause.
              // Convert that explicit Continue action into the same durable
              // pause/resume decision used by the foreground dialog.
              if (!active.isPaused &&
                  active.remainingSeconds(clock.now()) == 0 &&
                  !active.targetReachedAcknowledged) {
                final markedReached = await focus.pauseSpendSessionIfRunning(
                  reason: SpendPauseReason.targetReached,
                  expectedSessionId: active.id,
                );
                if (!markedReached) {
                  final current = focus.activeSpendSession;
                  if (current == null || current.id != active.id) return true;
                  if (!current.isPaused || focus.isBusy) return false;
                  if (current.pauseReason != SpendPauseReason.targetReached) {
                    return true;
                  }
                }
              }
              final resumed = await focus.resumeSpendSessionIfPaused(
                expectedSessionId: active.id,
              );
              final currentAfterResume = focus.activeSpendSession;
              if (!resumed &&
                  currentAfterResume != null &&
                  currentAfterResume.id == active.id &&
                  currentAfterResume.isPaused &&
                  currentAfterResume.pauseReason != SpendPauseReason.eyeBreak) {
                return false;
              }
              if (resumed) {
                _showNotificationActionMessage('Spend session resumed.');
              }
              return true;
            case 'finish':
              if (active.isPaused &&
                  active.pauseReason == SpendPauseReason.eyeBreak) {
                return true;
              }
              await focus.finishSpend(expectedSessionId: active.id);
              final remaining = focus.activeSpendSession;
              if (remaining != null && remaining.id == active.id) {
                // Do not ACK the durable notification action or report success
                // while the same session is still active.
                return false;
              }
              _showNotificationActionMessage('Spend session finished.');
              return true;
          }
          return true;

        case 'chess_session':
          final active = focus.activeChessSession;
          if (active == null || active.id != notification.sessionId) {
            return true;
          }
          switch (action) {
            case 'pause':
              final paused = await focus.pauseChessSessionIfRunning(
                expectedSessionId: active.id,
              );
              final current = focus.activeChessSession;
              if (!paused && (current == null || current.id != active.id)) {
                return true;
              }
              if (!paused && !current!.isPaused) return false;
              final shown = await notifications.showPausedSession(
                kind: 'chess_live',
                sessionId: active.id,
                title: 'Chess session paused',
                body: 'Your chess timer is paused. Resume when you return to play.',
              );
              if (!shown && !await _reconcileSessionNotifications()) {
                return false;
              }
              _showNotificationActionMessage('Chess session paused.');
              return true;
            case 'resume':
              final resumed = await focus.resumeChessSessionIfPaused(
                expectedSessionId: active.id,
              );
              if (resumed) {
                _showNotificationActionMessage('Chess session resumed.');
              } else {
                final current = focus.activeChessSession;
                if (current == null ||
                    current.id != active.id ||
                    !current.isPaused) {
                  return true;
                }
                if (focus.isBusy) return false;
                if (current.elapsedSeconds(clock.now()) >=
                    EconomyConfig.maxChessSessionSeconds) {
                  _showNotificationActionMessage(
                    'The chess time limit has been reached. Open the session to save it.',
                  );
                  return await _routeNotificationPayload(
                    'chess_session|${active.id}',
                  );
                }
                return false;
              }
              return true;
            case 'finish':
              final outcome = await focus.finishChessSession(
                expectedSessionId: active.id,
              );
              _showNotificationActionMessage(
                outcome.rewardsEarned > 0
                    ? 'Chess session saved: ${outcome.rewardsEarned} reward(s) earned.'
                    : 'Chess session saved. No full reward interval was reached.',
              );
              return true;
          }
          return true;

        case 'skill_session':
          final active = sessions.activeSession;
          if (active == null || active.id != notification.sessionId) {
            return true;
          }
          if (action == 'finish') {
            if (active.isPaused &&
                active.pauseReason == SkillSessionPauseReason.eyeBreak) {
              return true;
            }
            if (sessions.hasRegisteredSessionScreen(active.id)) {
              _bringSkillSessionToFront(active.id);
              sessions.requestFinishFlow(active.id);
              return true;
            }
            sessions.requestFinishFlow(active.id);
            return await _routeNotificationPayload(
              'skill_session|${active.id}',
            );
          }
          if (active.completionPlan != null) {
            // Completion needs the existing weight/confirmation flow on screen.
            return await _routeNotificationPayload(
              'skill_session|${active.id}',
            );
          }
          final skill =
              context.read<FoundationController>().skillById(active.skillId) ??
              context.read<ProfessionController>().skillById(active.skillId);
          final skillName = skill?.name ?? 'Skill practice';
          final skillCapSeconds =
              EconomyConfig.maxUnfinishedSessionHours * 3600;
          switch (action) {
            case 'pause':
              final paused = await sessions.pauseActiveSessionIfRunning(
                expectedSessionId: active.id,
                reason: SkillSessionPauseReason.manual,
              );
              final current = sessions.activeSession;
              if (!paused && (current == null || current.id != active.id)) {
                return true;
              }
              if (!paused && current!.isPaused) {
                if (current.pauseReason != SkillSessionPauseReason.manual) {
                  return true;
                }
              } else if (!paused) {
                return false;
              }
              final pauseDelivery = await Future.wait<bool>([
                notifications.cancelSkillCap(sessionId: active.id),
                notifications.cancelSkillLiveTimer(sessionId: active.id),
                notifications.showPausedSession(
                  kind: 'skill_live',
                  sessionId: active.id,
                  title: 'Practice paused: $skillName',
                  body: 'Your skill practice is paused. Resume when you are ready.',
                ),
              ]);
              if (pauseDelivery.any((ok) => !ok) &&
                  !await _reconcileSessionNotifications()) {
                return false;
              }
              _showNotificationActionMessage('Skill session paused.');
              return true;
            case 'resume':
              if (active.pauseReason != SkillSessionPauseReason.manual) {
                return true;
              }
              final elapsedBeforeResume = sessions.elapsedSeconds(active);
              if (elapsedBeforeResume >= skillCapSeconds) {
                _showNotificationActionMessage(
                  'The skill session limit has been reached. Open it to complete your session.',
                );
                return await _routeNotificationPayload(
                  'skill_session|${active.id}',
                );
              }
              final resumed = await sessions.resumeActiveSessionIfPaused(
                expectedSessionId: active.id,
              );
              if (!resumed) {
                final current = sessions.activeSession;
                if (current == null ||
                    current.id != active.id ||
                    !current.isPaused) {
                  return true;
                }
                return false;
              }
              final resumedSession = sessions.activeSession;
              if (resumedSession == null || resumedSession.id != active.id) {
                return true;
              }
              final elapsed = sessions.elapsedSeconds(resumedSession);
              final remaining = skillCapSeconds - elapsed;
              final resumeDelivery = await Future.wait<bool>([
                notifications.scheduleSkillCap(
                  sessionId: active.id,
                  delaySeconds: remaining > 0 ? remaining : 0,
                  skillName: skillName,
                ),
                notifications.showSkillLiveTimer(
                  sessionId: active.id,
                  skillName: skillName,
                  effectiveStartWallMs:
                      resumedSession.startedAt +
                      (resumedSession.pausedSeconds * 1000),
                ),
              ]);
              if (resumeDelivery.any((ok) => !ok) &&
                  !await _reconcileSessionNotifications()) {
                return false;
              }
              _showNotificationActionMessage('Skill session resumed.');
              return true;
          }
          return true;
        default:
          // Ignore unknown notification types; never act on an unrelated session.
          return true;
      }
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'life game notification actions',
          context: ErrorDescription(
            'while executing ${notification.action} for ${notification.type}',
          ),
        ),
      );
      _showNotificationActionMessage(
        'That session action could not be completed. Open the session to review it.',
      );
      // Do not ACK a failed action so it can be retried safely instead of
      // being silently dropped from the durable queue.
      return false;
    }
  }

  Future<bool> _routeNotificationPayload(String payload) async {
    if (!mounted) return true;
    final navContext = _contentNavigatorKey.currentContext;
    if (payload == 'eye_break') {
      final tracker = context.read<ScreenTimeTracker>();
      if (!tracker.isBreakPending) return true;
      final presented = Completer<bool>();
      final overlayResult = EyeBreakOverlay.show(
        context,
        returnLabel: 'your session',
        onPresented: () {
          if (!presented.isCompleted) presented.complete(true);
        },
      );
      unawaited(
        overlayResult.then(
          (result) {
            if (result != null && mounted) tracker.completeBreak();
            if (!presented.isCompleted) presented.complete(false);
          },
          onError: (Object error, StackTrace stackTrace) {
            FlutterError.reportError(
              FlutterErrorDetails(
                exception: error,
                stack: stackTrace,
                library: 'life game Eye Break notification',
                context: ErrorDescription(
                  'while presenting a pending Eye Break overlay',
                ),
              ),
            );
            if (!presented.isCompleted) presented.complete(false);
          },
        ),
      );
      // ACK only after the overlay has completed its first frame. If the
      // overlay queue is unavailable, the durable native tap remains retryable.
      return presented.future;
    }

    final notification = SessionNotificationPayload.tryParse(payload);
    if (notification == null) {
      // Unknown/legacy payloads cannot prove session ownership. Acknowledge
      // them instead of opening whichever session happens to be active.
      return true;
    }
    if (notification.action != null && notification.action != 'open') {
      return _executeSessionNotificationAction(notification);
    }
    if (navContext == null || !navContext.mounted) return false;
    if (_openingNotificationSessions.contains(notification.sessionId)) {
      return true;
    }

    switch (notification.type) {
      case 'spend_session':
        final session = context.read<FocusController>().activeSpendSession;
        if (session == null || session.id != notification.sessionId) {
          return true;
        }
        _openingNotificationSessions.add(session.id);
        return _launchTrackedNotificationRoute(
          sessionId: session.id,
          launch: (onPresented) =>
              FocusNavigation.openSpend(navContext, onPresented: onPresented),
        );

      case 'chess_session':
        final session = context.read<FocusController>().activeChessSession;
        if (session == null || session.id != notification.sessionId) {
          return true;
        }
        _openingNotificationSessions.add(session.id);
        return _launchTrackedNotificationRoute(
          sessionId: session.id,
          launch: (onPresented) =>
              FocusNavigation.openRecover(navContext, onPresented: onPresented),
        );

      case 'skill_session':
        final sessionService = context.read<SessionService>();
        final session = sessionService.activeSession;
        if (session == null || session.id != notification.sessionId) {
          return true;
        }
        if (sessionService.hasRegisteredSessionScreen(session.id)) {
          return _bringSkillSessionToFront(session.id);
        }
        final skill =
            context.read<FoundationController>().skillById(session.skillId) ??
            context.read<ProfessionController>().skillById(session.skillId);
        if (skill == null) return true;
        final navigator = _contentNavigatorKey.currentState;
        if (navigator == null) return false;
        _openingNotificationSessions.add(session.id);
        final route = navigator.push<void>(
          MaterialPageRoute<void>(
            settings: RouteSettings(
              name: '/skill-session-notification',
              arguments: session.id,
            ),
            builder: (_) => SkillSessionScreen(
              skillId: session.skillId,
              skillName: skill.name,
              sessionId: session.id,
            ),
          ),
        );
        unawaited(_releaseNotificationRoute(route, session.id));
        return true;
    }
    return true;
  }

  bool _bringSkillSessionToFront(String sessionId) {
    final navigator = _contentNavigatorKey.currentState;
    if (navigator == null || !navigator.mounted) return false;

    var found = false;
    navigator.popUntil((route) {
      final settings = route.settings;
      final isOwningRoute =
          (settings.name == '/skill-session' ||
              settings.name == '/skill-session-notification') &&
          settings.arguments == sessionId;
      if (isOwningRoute) {
        found = true;
        return true;
      }
      return route.isFirst;
    });
    return found;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    if (!_sessionRecoveryReady) {
      _resumeRefreshPending = true;
      return;
    }
    _scheduleDayBoundaryCheck();
    _scheduleDecayCheck();
    unawaited(_refreshAfterResume());
  }

  void _scheduleDayBoundaryCheck() {
    _dayBoundaryTimer?.cancel();
    if (!mounted || !_sessionRecoveryReady) return;

    final now = context.read<GuardedClock>().now().toLocal();
    final nextLocalMidnight = DateTime(now.year, now.month, now.day + 1);
    final untilBoundary = nextLocalMidnight.difference(now);
    final delay =
        (untilBoundary.isNegative ? Duration.zero : untilBoundary) +
        const Duration(milliseconds: 100);

    _dayBoundaryTimer = Timer(delay, () {
      _dayBoundaryTimer = null;
      if (!mounted || !_sessionRecoveryReady) return;

      _scheduleDayBoundaryCheck();
      unawaited(_refreshAfterResume());
    });
  }

  void _scheduleDecayCheck() {
    _decayTimer?.cancel();
    if (!mounted || !_sessionRecoveryReady) return;

    final now = context.read<GuardedClock>().now().toLocal();
    final nextDecay = FocusRules.nextDecayTime(now);
    final untilDecay = nextDecay.difference(now);
    final delay =
        (untilDecay.isNegative ? Duration.zero : untilDecay) +
        const Duration(milliseconds: 100);

    _decayTimer = Timer(delay, () {
      _decayTimer = null;
      if (!mounted || !_sessionRecoveryReady) return;

      _scheduleDecayCheck();
      unawaited(context.read<FocusController>().applyDailyDecayIfDue());
    });
  }

  Future<void> _refreshAfterResume() async {
    if (!mounted) return;
    if (_resumeRefreshRunning) {
      _resumeRefreshPending = true;
      return;
    }
    _resumeRefreshRunning = true;
    try {
      await context.read<FocusController>().applyDailyDecayIfDue();
      if (!mounted) return;
      await _reconcileSessionNotifications();
      if (!mounted) return;
      context.read<HomeController>().refresh();
      unawaited(context.read<PlanController>().refresh());
      await context.read<ReportController>().refresh();

      if (mounted) await _maybePresentYesterdayReport();
      if (mounted) await _handlePendingWidgetAction();
      if (mounted) await _drainNotificationTaps();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'life game MainShell',
          context: ErrorDescription('while refreshing after app resume'),
        ),
      );
    } finally {
      _resumeRefreshRunning = false;
      if (mounted && _sessionRecoveryReady && _resumeRefreshPending) {
        _resumeRefreshPending = false;
        unawaited(_refreshAfterResume());
      }
    }
  }

  Future<void> _onSessionRecoveryReady() async {
    _sessionRecoveryReady = true;
    _scheduleDayBoundaryCheck();
    _scheduleDecayCheck();
    await context.read<FocusController>().applyDailyDecayIfDue();
    if (!mounted) return;
    await _reconcileSessionNotifications();
    if (_resumeRefreshPending) {
      _resumeRefreshPending = false;
      await _refreshAfterResume();
      return;
    }
    await _maybePresentYesterdayReport();
    await _handlePendingWidgetAction();
    await _drainNotificationTaps();
  }

  Future<void> _maybePresentYesterdayReport() async {
    if (!mounted ||
        !_sessionRecoveryReady ||
        _reportCheckRunning ||
        _reportRouteOpen) {
      return;
    }

    _reportCheckRunning = true;
    try {
      final navigator = _contentNavigatorKey.currentState;
      if (navigator == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_maybePresentYesterdayReport());
        });
        return;
      }
      final reportController = context.read<ReportController>();
      final dayKey = await reportController.prepareYesterdayReport();
      if (!mounted || dayKey == null) return;

      _reportRouteOpen = true;

      final routeResult = navigator.push<void>(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/daily-report-auto'),
          builder: (_) => DailyReportScreen(dayKey: dayKey),
        ),
      );
      try {
        await reportController.markYesterdayReportPresented(dayKey);
      } catch (error, stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'life game MainShell',
            context: ErrorDescription(
              'while recording Daily Report presentation',
            ),
          ),
        );
      }
      await routeResult;
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'life game MainShell',
          context: ErrorDescription('while preparing the previous day report'),
        ),
      );
      return;
    } finally {
      _reportRouteOpen = false;
      _reportCheckRunning = false;
    }

    if (mounted) {
      await _maybePresentYesterdayReport();
      if (mounted) {
        await _handlePendingWidgetAction();
        await _drainNotificationTaps();
      }
    }
  }

  Widget _createPage(int index) => switch (index) {
    0 => HomeScreen(onOpenProfile: _openProfile),
    1 => const FoundationScreen(),
    2 => const ProfessionTab(),
    3 => const BusinessScreen(),
    4 => const PlanScreen(),
    _ => const SizedBox.shrink(),
  };

  Future<void> _openProfile() async {
    final navigator = _contentNavigatorKey.currentState;
    if (navigator == null) return;

    await navigator.push<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/profile'),
        builder: (_) =>
            ProfileScreen(onReplayOnboarding: widget.onReplayOnboarding),
      ),
    );
  }

  void _selectTab(int index) {
    if (index < 0 || index >= _pageCache.length) return;

    // A tab selection always returns the nested navigator to its root first.
    _contentNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    _selectedIndex.value = index;

    if (_pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
      return;
    }

    // This is only expected during the first frame or while the shell is
    // rebuilding. Defer the navigation rather than dropping the user's tap.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pageController.hasClients) return;
      _pageController.jumpToPage(index);
    });
  }

  void _handlePageChanged(int index) {
    if (_selectedIndex.value != index) {
      _selectedIndex.value = index;
    }
  }

  void _handleNestedNavigatorBack() {
    final navigator = _contentNavigatorKey.currentState;
    if (navigator == null) return;

    unawaited(navigator.maybePop<void>().then<void>((_) {}));
  }

  @override
  void dispose() {
    _widgetFocusController?.removeListener(_onFocusControllerChanged);
    _widgetHomeController?.removeListener(_pushWidgetSnapshot);
    _screenTimeTracker?.longRestResetCount.removeListener(_onLongRestReset);
    _notificationService?.setOnNotificationTap(null);
    final widgetSub = _widgetActionSubscription;
    if (widgetSub != null) unawaited(widgetSub.cancel());
    WidgetsBinding.instance.removeObserver(this);
    _dayBoundaryTimer?.cancel();
    _dayBoundaryTimer = null;
    _decayTimer?.cancel();
    _decayTimer = null;
    _pageController.dispose();
    _selectedIndex.dispose();
    _subrouteOpen.dispose();
    _hideNavigation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NavigatorPopHandler<void>(
        onPopWithResult: (_) => _handleNestedNavigatorBack(),
        child: Navigator(
          key: _contentNavigatorKey,
          observers: [_routeObserver],
          onGenerateRoute: (settings) => MaterialPageRoute<void>(
            settings: settings,
            builder: (navigatorContext) => SessionRecoveryCoordinator(
              onRecoveryReady: _onSessionRecoveryReady,
              child: ValueListenableBuilder<bool>(
                valueListenable: _subrouteOpen,
                builder: (context, subrouteOpen, _) {
                  return ValueListenableBuilder<bool>(
                    valueListenable: _hideNavigation,
                    builder: (context, hideNavigation, _) {
                      return ValueListenableBuilder<bool>(
                        valueListenable: context
                            .read<OverlayQueue>()
                            .visibility,
                        builder: (context, overlayVisible, _) {
                          final canSwipeBetweenTabs =
                              !subrouteOpen &&
                              !hideNavigation &&
                              !overlayVisible;

                          return PageView.builder(
                            controller: _pageController,
                            itemCount: _pageCache.length,
                            pageSnapping: true,
                            physics: canSwipeBetweenTabs
                                ? const PageScrollPhysics(
                                    parent: ClampingScrollPhysics(),
                                  )
                                : const NeverScrollableScrollPhysics(),
                            onPageChanged: _handlePageChanged,
                            itemBuilder: (context, pageIndex) {
                              _pageCache[pageIndex] ??= _createPage(pageIndex);
                              return _KeepAliveTabPage(
                                child: _pageCache[pageIndex]!,
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: ValueListenableBuilder<bool>(
        valueListenable: _hideNavigation,
        builder: (context, hideNavigation, _) => ValueListenableBuilder<bool>(
          valueListenable: context.read<OverlayQueue>().visibility,
          builder: (context, overlayVisible, _) {
            if (hideNavigation || overlayVisible) {
              return const SizedBox.shrink();
            }
            return ValueListenableBuilder<bool>(
              valueListenable: _subrouteOpen,
              builder: (context, subrouteOpen, _) =>
                  ValueListenableBuilder<int>(
                    valueListenable: _selectedIndex,
                    builder: (context, selectedIndex, _) => ShellNavigationBar(
                      selectedIndex: subrouteOpen ? null : selectedIndex,
                      onDestinationSelected: _selectTab,
                    ),
                  ),
            );
          },
        ),
      ),
    );
  }
}

/// Keeps each visited tab mounted after it moves outside the PageView viewport.
/// This preserves scroll positions, local widget state and screen controllers
/// just as the previous IndexedStack implementation did.
class _KeepAliveTabPage extends StatefulWidget {
  const _KeepAliveTabPage({required this.child});

  final Widget child;

  @override
  State<_KeepAliveTabPage> createState() => _KeepAliveTabPageState();
}

class _KeepAliveTabPageState extends State<_KeepAliveTabPage>
    with AutomaticKeepAliveClientMixin<_KeepAliveTabPage> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
