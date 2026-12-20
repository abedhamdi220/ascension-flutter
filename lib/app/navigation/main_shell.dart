import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:life_game/app/navigation/main_shell_route_observer.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/features/skills/presentation/widgets/session_recovery_coordinator.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/enums/attention_zone_enum.dart';
import 'package:life_game/core/enums/day_tier_enum.dart';
import 'package:life_game/core/services/eye_break_notification_service.dart';
import 'package:life_game/core/services/home_widget_service.dart';
import 'package:life_game/core/services/overlay_queue.dart';
import 'package:life_game/core/services/screen_time_tracker.dart';
import 'package:life_game/features/focus/presentation/focus_navigation.dart';
import 'package:life_game/features/home/presentation/screens/home_screen.dart';
import 'package:life_game/features/foundation/presentation/screens/foundation_screen.dart';
import 'package:life_game/features/profession/presentation/screens/profession_picker_screen.dart';
import 'package:life_game/features/business/presentation/screens/business_screen.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/features/plan/presentation/screens/plan_screen.dart';
import 'package:life_game/core/domain/focus_rules.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:life_game/features/report/presentation/controllers/report_controller.dart';
import 'package:life_game/features/home/presentation/controllers/home_controller.dart';
import 'package:life_game/features/report/presentation/screens/daily_report_screen.dart';
import 'package:life_game/features/profile/presentation/screens/profile_screen.dart';


class MainShell extends StatefulWidget {
  const MainShell({
    required this.onReplayOnboarding,
    super.key,
  });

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
  late final _routeObserver = MainShellRouteObserver(
    onRouteStateChanged: (hasSubroute, shouldHideNavigation) {
      if (!mounted) return;
      _subrouteOpen.value = hasSubroute;
      _hideNavigation.value = shouldHideNavigation;
    },
  );

  final List<Widget?> _pageCache = List<Widget?>.filled(5, null);
  bool _sessionRecoveryReady = false;
  bool _reportCheckRunning = false;
  bool _reportRouteOpen = false;
  bool _resumeRefreshPending = false;
  bool _resumeRefreshRunning = false;
  Timer? _dayBoundaryTimer;
  Timer? _decayTimer;
  HomeWidgetService? _homeWidgetService;
  FocusController? _widgetFocusController;
  HomeController? _widgetHomeController;
  StreamSubscription<HomeWidgetAction>? _widgetActionSubscription;
  bool _widgetActionHandling = false;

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
    // ScreenTimeTracker is a lazy provider. Eagerly creating it during MainShell
    // setup restores a persisted Android break_due on cold start, even before
    // the user enters one of the work screens that normally owns a scope.
    context.read<ScreenTimeTracker>();
    unawaited(notifications.setEnabled(prefs.eyeBreakEnabled));
    if (prefs.eyeBreakEnabled) {
      unawaited(notifications.requestPermission());
    }
    final service = context.read<HomeWidgetService>();
    _homeWidgetService = service;
    _widgetFocusController = context.read<FocusController>()
      ..addListener(_pushWidgetSnapshot);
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

  void _pushWidgetSnapshot() {
    final service = _homeWidgetService;
    final focus = _widgetFocusController;
    final home = _widgetHomeController;
    if (service == null || focus == null || home == null) return;
    final strings = AppStrings.instance;
    final zone = switch (home.attentionZone) {
      AttentionZoneEnum.deepFocus => strings.zoneDeepFocus,
      AttentionZoneEnum.sustained => strings.zoneSustained,
      AttentionZoneEnum.fragmented => strings.zoneFragmented,
      AttentionZoneEnum.popcorn => strings.zonePopcorn,
      AttentionZoneEnum.critical => strings.zoneCritical,
    };
    final rank = switch (home.dailyTier) {
      DayTierEnum.blackIron => strings.dailyBlackIron,
      DayTierEnum.bronze => strings.dailyBronze,
      DayTierEnum.silver => strings.dailySilver,
      DayTierEnum.gold => strings.dailyGold,
      DayTierEnum.epic => strings.dailyEpic,
      DayTierEnum.legendary => strings.dailyLegendary,
    };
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
      context.read<HomeController>().refresh();
      await context.read<ReportController>().refresh();

      if (mounted) await _maybePresentYesterdayReport();
      if (mounted) await _handlePendingWidgetAction();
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
    if (_resumeRefreshPending) {
      _resumeRefreshPending = false;
      await _refreshAfterResume();
      return;
    }
    await _maybePresentYesterdayReport();
    await _handlePendingWidgetAction();
  }

  Future<void> _maybePresentYesterdayReport() async {
    if (!mounted || !_sessionRecoveryReady ||
        _reportCheckRunning || _reportRouteOpen) {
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
            context: ErrorDescription('while recording Daily Report presentation'),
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
        builder: (_) => ProfileScreen(onReplayOnboarding: widget.onReplayOnboarding),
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
    _widgetFocusController?.removeListener(_pushWidgetSnapshot);
    _widgetHomeController?.removeListener(_pushWidgetSnapshot);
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
                        valueListenable:
                            context.read<OverlayQueue>().visibility,
                        builder: (context, overlayVisible, _) {
                          final canSwipeBetweenTabs = !subrouteOpen &&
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
        builder: (context, hideNavigation, _) =>
            ValueListenableBuilder<bool>(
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
                builder: (context, selectedIndex, _) => _ShellNavigationBar(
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

class _ShellNavigationBar extends StatelessWidget {
  const _ShellNavigationBar({
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int? selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final labels = [
      strings.homeTab,
      strings.tabFoundation,
      strings.tabProfession,
      strings.tabBusiness,
      strings.tabPlan,
    ];
    final icons = AppAssets.navigationIcons;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final inactiveColor = isLight
        ? AppColors.navigationLightInactive
        : AppColors.navigationDarkInactive;
    final activeColor = isLight
        ? AppColors.navigationLightActive
        : AppColors.navigationDarkActive;
    final backgroundColor = isLight
        ? AppColors.navigationLightBackground
        : AppColors.navigationDarkBackground;
    final borderColor = isLight
        ? AppColors.navigationLightBorder
        : AppColors.navigationDarkBorder;

    final viewportWidth = MediaQuery.sizeOf(context).width;
    final iconSize = AppSizes.bottomNavigationIconSizeForWidth(viewportWidth);
    final labelFontSize =
        AppSizes.bottomNavigationLabelSizeForWidth(viewportWidth);
    final itemGap = AppSizes.bottomNavigationGapForWidth(viewportWidth);
    final navigationPadding =
        AppSizes.bottomNavigationPaddingForWidth(viewportWidth);
    final textScaler = MediaQuery.textScalerOf(context);
    final scaledLabelFontSize = textScaler.scale(labelFontSize);
    final labelLineCount = scaledLabelFontSize > labelFontSize * 1.3 ? 2 : 1;
    final scaledLabelHeight = scaledLabelFontSize * 1.1 * labelLineCount;
    final contentHeight = iconSize + itemGap + scaledLabelHeight;
    final navigationHeight = math.max(
      AppSizes.bottomNavigationHeightForWidth(viewportWidth),
      contentHeight + navigationPadding.vertical,
    ).toDouble();

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          top: BorderSide(color: borderColor, width: AppSizes.borderWidth),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.center,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SizedBox(
              height: navigationHeight,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: navigationPadding.left,
                ),
                child: Row(
                  children: List.generate(labels.length, (index) {
                    final isSelected = selectedIndex == index;
                    final color = isSelected ? activeColor : inactiveColor;

                    return Expanded(
                      child: Semantics(
                        button: true,
                        selected: isSelected,
                        label: labels[index],
                        child: InkWell(
                          onTap: () => onDestinationSelected(index),
                          splashColor: activeColor.withValues(alpha: 0.08),
                          highlightColor: activeColor.withValues(alpha: 0.05),
                          child: Padding(
                            padding: EdgeInsets.only(
                              top: navigationPadding.top,
                              bottom: navigationPadding.bottom,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AppSvgIcon(
                                  icons[index],
                                  size: iconSize,
                                  color: color,
                                ),
                                SizedBox(height: itemGap),
                                Text(
                                  labels[index],
                                  maxLines: 2,
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: color,
                                    fontSize: labelFontSize,
                                    height: 1.1,
                                    letterSpacing: 0.1,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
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
