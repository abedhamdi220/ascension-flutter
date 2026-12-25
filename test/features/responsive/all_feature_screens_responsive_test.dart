import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:life_game/app/bootstrap/app_bootstrap.dart';
import 'package:life_game/app/bootstrap/app_dependencies.dart';
import 'package:life_game/app/di/app_providers.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/hive_service.dart';
import 'package:life_game/core/domain/plan_rules.dart';
import 'package:life_game/core/enums/attention_event_enum.dart';
import 'package:life_game/core/enums/project_type_enum.dart';
import 'package:life_game/core/enums/project_txn_type_enum.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/models/attention_record_model.dart';
import 'package:life_game/core/models/characteristic_model.dart';
import 'package:life_game/core/models/goal_model.dart';
import 'package:life_game/core/models/profile_model.dart';
import 'package:life_game/core/models/project_model.dart';
import 'package:life_game/core/models/profession_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/services/attention_service.dart';
import 'package:life_game/core/services/overlay_queue.dart';
import 'package:life_game/core/services/screen_time_tracker.dart';
import 'package:life_game/core/services/session_notification_service.dart';
import 'package:life_game/core/services/wakelock_service.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_backdrop.dart';
import 'package:life_game/features/business/presentation/screens/business_screen.dart';
import 'package:life_game/features/business/presentation/screens/project_screen.dart';
import 'package:life_game/features/business/presentation/widgets/add_project_sheet.dart';
import 'package:life_game/features/business/presentation/widgets/transaction_sheet.dart';
import 'package:life_game/features/eye_break/presentation/screens/eye_break_overlay.dart';
import 'package:life_game/features/focus/presentation/screens/add_spend_item_sheet.dart';
import 'package:life_game/features/focus/presentation/screens/focus_warning_sheet.dart';
import 'package:life_game/features/focus/presentation/screens/recover_result_screen.dart';
import 'package:life_game/features/focus/presentation/screens/recover_result_sheet.dart';
import 'package:life_game/features/focus/presentation/screens/recover_sheet.dart';
import 'package:life_game/features/focus/presentation/screens/schulte_screen.dart';
import 'package:life_game/features/focus/presentation/screens/spend_session_screen.dart';
import 'package:life_game/features/focus/presentation/screens/spend_sheet.dart';
import 'package:life_game/features/focus/presentation/screens/stroop_screen.dart';
import 'package:life_game/features/foundation/presentation/screens/foundation_screen.dart';
import 'package:life_game/features/foundation/presentation/widgets/add_subskill_sheet.dart';
import 'package:life_game/features/home/presentation/screens/home_screen.dart';
import 'package:life_game/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:life_game/features/plan/presentation/screens/add_goal_sheet.dart';
import 'package:life_game/features/plan/presentation/controllers/plan_controller.dart';
import 'package:life_game/features/plan/presentation/screens/goal_complete_overlay.dart';
import 'package:life_game/features/plan/presentation/screens/goal_screen.dart';
import 'package:life_game/features/plan/presentation/screens/plan_screen.dart';
import 'package:life_game/features/plan/presentation/widgets/add_task_sheet.dart';
import 'package:life_game/features/profession/presentation/screens/profession_picker_screen.dart';
import 'package:life_game/features/profession/presentation/screens/profession_screen.dart';
import 'package:life_game/features/profession/presentation/screens/skill_tree_screen.dart';
import 'package:life_game/features/profile/presentation/screens/achievements_screen.dart';
import 'package:life_game/features/profile/presentation/screens/inventory_screen.dart';
import 'package:life_game/features/profile/presentation/screens/profile_screen.dart';
import 'package:life_game/features/profile/presentation/screens/statistics_screen.dart';
import 'package:life_game/features/report/presentation/screens/daily_report_screen.dart';
import 'package:life_game/features/report/presentation/screens/daily_reports_screen.dart';
import 'package:life_game/features/settings/presentation/screens/settings_screen.dart';
import 'package:life_game/features/skills/presentation/screens/skill_page.dart';
import 'package:life_game/features/skills/presentation/screens/skill_session_screen.dart';
import 'package:life_game/features/skills/presentation/widgets/add_skill_sheet.dart';
import 'package:life_game/features/skills/presentation/widgets/session_result_sheet.dart';
import 'package:life_game/features/splash/presentation/screens/splash_screen.dart';
import 'package:life_game/app/navigation/widgets/shell_navigation_bar.dart';

/// These are logical-pixel viewports, not hardware model names. They cover
/// compact phones, common phones, accessibility text, tablets and landscape.
const _viewports =
<({String label, double width, double height, double scale})>[
  (label: 'compact phone', width: 320, height: 568, scale: 1.0),
  (label: 'compact phone landscape', width: 568, height: 320, scale: 1.0),
  (
  label: 'compact phone / large text',
  width: 320,
  height: 640,
  scale: 2.0,
  ),
  (label: 'small phone', width: 360, height: 740, scale: 1.0),
  (label: 'small phone landscape', width: 640, height: 360, scale: 1.0),
  (label: 'standard phone', width: 390, height: 844, scale: 1.3),
  (label: 'large phone / large text', width: 430, height: 932, scale: 1.6),
  (label: 'tablet portrait', width: 600, height: 960, scale: 1.3),
  (label: 'tablet landscape', width: 960, height: 600, scale: 1.0),
  (label: 'desktop wide', width: 1280, height: 800, scale: 1.0),
];

late AppDependencies _dependencies;
late Directory _hiveTestDirectory;

const _responsiveSessionNotificationChannel = MethodChannel(
  'com.example.game/session_notification_responsive_test',
);
const _responsiveSessionNotificationService = SessionNotificationService(
  channel: _responsiveSessionNotificationChannel,
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      _responsiveSessionNotificationChannel,
          (_) async => true,
    );
    SharedPreferences.setMockInitialValues(<String, Object>{
      PrefKeys.isDarkMode: true,
      PrefKeys.onboardingComplete: true,
      PrefKeys.eyeBreakEnabled: false,
      PrefKeys.spendSessionNotificationsEnabled: false,
      PrefKeys.chessSessionNotificationsEnabled: false,
      PrefKeys.skillSessionNotificationsEnabled: false,
    });

    _hiveTestDirectory = await Directory.systemTemp.createTemp(
      'ascension-responsive-audit-',
    );
    // Open Hive against an isolated temporary directory first. AppBootstrap
    // then sees the service as ready and preserves the production path.
    await HiveService.init(testPath: _hiveTestDirectory.path);
    _dependencies = await AppBootstrap.initialize();
    await _seedResponsiveAuditData();
  });

  tearDownAll(() async {
    try {
      _dependencies.themeController.dispose();
      _dependencies.sessionService.dispose();
      await HiveService.close().timeout(const Duration(seconds: 5));
    } on TimeoutException {
      // Eager controllers (e.g. AchievementController / InventoryController)
      // trigger unawaited Hive writes inside FakeAsync widget tests; if a
      // box close mutex stays pending at shutdown, don't hang the test run.
    } finally {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        _responsiveSessionNotificationChannel,
        null,
      );
      if (await _hiveTestDirectory.exists()) {
        try {
          await _hiveTestDirectory.delete(recursive: true);
        } on FileSystemException {
          // Best-effort cleanup if Windows still holds a lock handle.
        }
      }
    }
  });

  group('responsive screen inventory — all feature areas', () {
    for (final screen in _responsiveScreens) {
      testWidgets('${screen.name} fits the responsive viewport matrix', (
          tester,
          ) async {
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        for (final viewport in _viewports) {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = Size(viewport.width, viewport.height);

          await tester.pumpWidget(
            _responsiveApp(screen.builder(), textScale: viewport.scale),
          );
          // Use bounded pumps rather than pumpAndSettle: several legitimate
          // screens own countdowns, display tickers or repeating animations.
          await tester.pump(const Duration(milliseconds: 120));
          await tester.pump();

          expect(
            tester.takeException(),
            isNull,
            reason:
            '${screen.name} overflowed or failed at '
                '${viewport.width.toInt()}×${viewport.height.toInt()}dp, '
                'text scale ${viewport.scale} (${viewport.label}).',
          );

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          final disposalException = tester.takeException();
          expect(
            disposalException,
            isNull,
            reason: '${screen.name} failed while leaving ${viewport.label}.',
          );
        }
      });
    }
  });

  for (final viewport in _viewports) {
    testWidgets('active Skill session stays responsive at ${viewport.label}', (
        tester,
        ) async {
      // Register cleanup before the first asynchronous operation. If session
      // creation or widget mounting fails, the Hive session and test view are
      // still given a deterministic cleanup path.
      addTearDown(() async {
        try {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          final active = _dependencies.sessionService.activeSession;
          if (active?.skillId == 'responsive-profession-skill' &&
              active?.completionPlan == null) {
            await tester.runAsync(
                  () => _dependencies.sessionService.discardActiveSessionIfMatches(
                active!.id,
              ),
            );
          }
          expect(
            tester.takeException(),
            isNull,
            reason: 'Active Skill session cleanup failed at ${viewport.label}.',
          );
        } finally {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        }
      });

      expect(
        _dependencies.sessionService.activeSession,
        isNull,
        reason:
        'A previous active Skill session leaked into ${viewport.label}.',
      );

      final session = await tester.runAsync(
            () => _dependencies.sessionService.startSession(
          skillId: 'responsive-profession-skill',
        ),
      );
      expect(
        session,
        isNotNull,
        reason: 'Active Skill session failed to start at ${viewport.label}.',
      );

      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(viewport.width, viewport.height);
      await tester.pumpWidget(
        _responsiveApp(
          SkillSessionScreen(
            skillId: 'responsive-profession-skill',
            skillName: 'Responsive QA Skill',
            sessionId: session!.id,
            wakelockService: _noOpWakelockService(),
          ),
          textScale: viewport.scale,
        ),
      );
      await tester.pump(const Duration(milliseconds: 180));
      expect(
        tester.takeException(),
        isNull,
        reason:
        'Active Skill session failed at ${viewport.width}×'
            '${viewport.height}dp with text scale ${viewport.scale}.',
      );
    }, timeout: const Timeout(Duration(seconds: 60)));
  }

  testWidgets(
    'active Spend session stays responsive across the viewport matrix',
        (tester) async {
      // Register cleanup before persistence so a failed write or pump cannot
      // leave a session marker behind for later widget tests.
      addTearDown(() async {
        try {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await tester.runAsync(
                () => _dependencies.preferences.clearActiveSpendSession(),
          );
        } finally {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        }
      });

      final now = _dependencies.clock.now().toUtc().millisecondsSinceEpoch;
      await tester.runAsync(
            () => _dependencies.preferences.setActiveSpendSession(
          jsonEncode(<String, Object>{
            'id': 'responsive-spend-session',
            'itemId': 'responsive-spend-item',
            'itemName': 'Responsive QA focus activity',
            'lossPer10Min': 5,
            'startedAt': now - 15000,
            'targetSeconds': 600,
            'accumulatedSeconds': 0,
            'isPaused': false,
            'targetReachedAcknowledged': false,
          }),
        ),
      );

      for (final viewport in _viewports) {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(viewport.width, viewport.height);
        await tester.pumpWidget(
          _responsiveApp(
            SpendSessionScreen(
              wakelockService: WakelockService(
                enable: () async {},
                disable: () async {},
              ),
            ),
            textScale: viewport.scale,
          ),
        );
        await tester.pump(const Duration(milliseconds: 180));
        expect(
          tester.takeException(),
          isNull,
          reason:
          'Active Spend session failed at ${viewport.width}×'
              '${viewport.height}dp with text scale ${viewport.scale}.',
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        expect(
          tester.takeException(),
          isNull,
          reason:
          'Active Spend session failed to dispose at ${viewport.label}.',
        );
      }
    },
  );

  testWidgets('form sheets remain usable while the software keyboard is open', (
      tester,
      ) async {
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final sheets = _responsiveScreens.where(
          (screen) => screen.name.toLowerCase().contains('sheet'),
    );
    for (final screen in sheets) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      await tester.pumpWidget(
        _responsiveApp(
          screen.builder(),
          textScale: 1.3,
          viewInsets: const EdgeInsets.only(bottom: 264),
        ),
      );
      await tester.pump(const Duration(milliseconds: 180));
      expect(
        tester.takeException(),
        isNull,
        reason:
        '${screen.name} failed with the keyboard visible on a compact '
            '320×640dp viewport.',
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(
        tester.takeException(),
        isNull,
        reason: '${screen.name} failed to dispose after keyboard simulation.',
      );
    }
  });

  testWidgets('all feature surfaces respect compact device safe areas', (
      tester,
      ) async {
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    for (final screen in _responsiveScreens) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      await tester.pumpWidget(
        _responsiveApp(
          screen.builder(),
          textScale: 1.2,
          padding: const EdgeInsets.only(top: 28, bottom: 24),
          viewPadding: const EdgeInsets.only(top: 28, bottom: 24),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        tester.takeException(),
        isNull,
        reason: '${screen.name} overflowed within compact device safe areas.',
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(
        tester.takeException(),
        isNull,
        reason: '${screen.name} failed to dispose after safe-area simulation.',
      );
    }
  });

  testWidgets('goal completion overlay fits every viewport configuration', (
      tester,
      ) async {
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    for (final viewport in _viewports) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(viewport.width, viewport.height);
      await tester.pumpWidget(
        _responsiveApp(
          _GoalCompletionOverlayHarness(event: _sampleGoalCompletionEvent()),
          textScale: viewport.scale,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();

      expect(
        tester.takeException(),
        isNull,
        reason:
        'Goal completion overlay failed at ${viewport.width}×'
            '${viewport.height}dp with text scale ${viewport.scale}.',
      );
      final continueButton = find.text('Continue');
      expect(
        continueButton,
        findsOneWidget,
        reason:
        'Goal completion action must remain present at ${viewport.label}.',
      );
      await tester.tap(continueButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));
      await tester.pump();
      expect(
        tester.takeException(),
        isNull,
        reason: 'Goal completion overlay failed to close at ${viewport.label}.',
      );
      expect(
        find.text('Continue'),
        findsNothing,
        reason:
        'Goal completion overlay did not dismiss after tapping Continue '
            'at ${viewport.label}.',
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('five-item shell navigation stays usable at compact widths', (
      tester,
      ) async {
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    for (final viewport in _viewports.take(5)) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(viewport.width, viewport.height);
      await tester.pumpWidget(
        _responsiveApp(
          Scaffold(
            body: const SizedBox.expand(),
            bottomNavigationBar: ShellNavigationBar(
              selectedIndex: 0,
              onDestinationSelected: (_) {},
            ),
          ),
          textScale: viewport.scale,
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(
        tester.takeException(),
        isNull,
        reason:
        'Shell navigation overflowed at ${viewport.width}dp and '
            'text scale ${viewport.scale}.',
      );
      expect(find.byType(ShellNavigationBar), findsOneWidget);
      for (final label in const [
        'Home',
        'Foundation',
        'Profession',
        'Business',
        'Plan',
      ]) {
        expect(
          find.text(label),
          findsOneWidget,
          reason: '$label should remain visible.',
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(
        tester.takeException(),
        isNull,
        reason: 'Shell navigation failed to dispose at ${viewport.label}.',
      );
    }
  });
}

class _ResponsiveScreenCase {
  const _ResponsiveScreenCase(this.name, this.builder);

  final String name;
  final Widget Function() builder;
}

final _responsiveScreens = <_ResponsiveScreenCase>[
  _ResponsiveScreenCase(
    'Splash / splash',
        () => const SplashScreen(delay: Duration.zero),
  ),
  _ResponsiveScreenCase(
    'Onboarding / onboarding',
        () => OnboardingScreen(onCompleted: () {}),
  ),
  _ResponsiveScreenCase(
    'Home / dashboard',
        () => HomeScreen(onOpenProfile: () {}),
  ),
  _ResponsiveScreenCase(
    'Foundation / dashboard',
        () => const FoundationScreen(),
  ),
  _ResponsiveScreenCase(
    'Foundation / add sub-skill sheet',
        () => _BottomSheetHarness(
      child: AddSubskillSheet(
        roots: <SkillModel>[
          HiveService.box<SkillModel>(BoxNames.skill)
              .get('responsive-foundation-skill')!,
        ],
        initialRootId: 'responsive-foundation-skill',
      ),
    ),
  ),
  _ResponsiveScreenCase(
    'Profession / picker and main tab',
        () => const ProfessionTab(),
  ),
  _ResponsiveScreenCase(
    'Profession / picker page',
        () => const ProfessionPickerScreen(),
  ),
  _ResponsiveScreenCase(
    'Profession / profession details',
        () => const ProfessionScreen(),
  ),
  _ResponsiveScreenCase(
    'Profession / skill tree',
        () => const SkillTreeScreen(rootSkillId: 'responsive-profession-skill'),
  ),
  _ResponsiveScreenCase(
    'Skills / skill details',
        () => const SkillPage(skillId: 'responsive-profession-skill'),
  ),
  _ResponsiveScreenCase(
    'Skills / add skill sheet',
        () => const _BottomSheetHarness(
      child: AddSkillSheet(title: 'Add a responsive skill', onSave: _noOpSave),
    ),
  ),
  _ResponsiveScreenCase(
    'Skills / session result sheet',
        () => _BottomSheetHarness(
      child: SessionResultSheet(sessionService: _dependencies.sessionService),
    ),
  ),
  _ResponsiveScreenCase(
    'Skills / no active session state',
        () => SkillSessionScreen(
      skillId: 'responsive-profession-skill',
      skillName: 'Responsive QA Skill',
      sessionId: 'responsive-session-not-started',
      wakelockService: _noOpWakelockService(),
    ),
  ),
  _ResponsiveScreenCase('Business / dashboard', () => const BusinessScreen()),
  _ResponsiveScreenCase(
    'Business / add project sheet',
        () => const _BottomSheetHarness(child: AddProjectSheet()),
  ),
  _ResponsiveScreenCase(
    'Business / purchase transaction sheet',
        () => const _BottomSheetHarness(
      child: TransactionSheet(
        projectId: 'responsive-project',
        type: ProjectTxnTypeEnum.purchase,
        currentBalanceCents: 250000,
      ),
    ),
  ),
  _ResponsiveScreenCase(
    'Business / project details',
        () => const ProjectScreen(projectId: 'responsive-project'),
  ),
  _ResponsiveScreenCase('Plan / dashboard', () => const PlanScreen()),
  _ResponsiveScreenCase(
    'Plan / goal details',
        () => const GoalScreen(goalId: 'responsive-goal'),
  ),
  _ResponsiveScreenCase(
    'Plan / add goal sheet',
        () => const _BottomSheetHarness(child: AddGoalSheet()),
  ),
  _ResponsiveScreenCase(
    'Plan / add task sheet',
        () => _BottomSheetHarness(
      child: AddTaskSheet(
        goal: HiveService.box<GoalModel>(BoxNames.goal).get('responsive-goal')!,
      ),
    ),
  ),
  _ResponsiveScreenCase(
    'Profile / profile page',
        () => ProfileScreen(onReplayOnboarding: () async {}),
  ),
  _ResponsiveScreenCase(
    'Profile / achievements',
        () => const AchievementsScreen(),
  ),
  _ResponsiveScreenCase('Profile / inventory', () => const InventoryScreen()),
  _ResponsiveScreenCase('Profile / statistics', () => const StatisticsScreen()),
  _ResponsiveScreenCase(
    'Report / daily reports list',
        () => const DailyReportsScreen(),
  ),
  _ResponsiveScreenCase(
    'Report / daily report details',
        () => DailyReportScreen(dayKey: DayKey.of(_dependencies.clock.now())),
  ),
  _ResponsiveScreenCase(
    'Settings / settings page',
        () => SettingsScreen(onReplayOnboarding: () async {}),
  ),
  _ResponsiveScreenCase(
    'Focus / recover selector sheet',
        () => const _BottomSheetHarness(child: RecoverSheet()),
  ),
  _ResponsiveScreenCase('Focus / Schulte game', () => const SchulteScreen()),
  _ResponsiveScreenCase('Focus / Stroop game', () => const StroopScreen()),
  _ResponsiveScreenCase(
    'Focus / Spend selector sheet',
        () => const _BottomSheetHarness(child: SpendSheet()),
  ),
  _ResponsiveScreenCase(
    'Focus / add Spend activity sheet',
        () => const _BottomSheetHarness(child: AddSpendItemSheet()),
  ),
  _ResponsiveScreenCase(
    'Focus / no active Spend session state',
        () => SpendSessionScreen(
      wakelockService: WakelockService(
        enable: () async {},
        disable: () async {},
      ),
    ),
  ),
  _ResponsiveScreenCase(
    'Focus / low-attention warning sheet',
        () => const _BottomSheetHarness(child: FocusWarningSheet(attention: 18)),
  ),
  _ResponsiveScreenCase(
    'Focus / recovery result page',
        () => const RecoverResultScreen(
      score: 82,
      beforeAttention: 20,
      afterAttention: 35,
      appliedDelta: 15,
      primaryMetricLabel: 'TIME',
      primaryMetricValue: '01:42',
      secondaryMetricLabel: 'Best',
      secondaryMetricValue: '01:58',
    ),
  ),
  _ResponsiveScreenCase(
    'Focus / recovery result sheet',
        () => _BottomSheetHarness(
      child: RecoverResultSheet(
        gameName: 'Schulte table',
        score: 82,
        result: _sampleAttentionResult(),
        primaryMetricLabel: 'TIME',
        primaryMetricValue: '01:42',
      ),
    ),
  ),
  _ResponsiveScreenCase(
    'Eye Break / full-screen rest overlay',
        () => EyeBreakOverlay(
      returnLabel: 'Return to session',
      wakelockService: WakelockService(
        enable: () async {},
        disable: () async {},
      ),
    ),
  ),
];

WakelockService _noOpWakelockService() =>
    WakelockService(enable: () async {}, disable: () async {});

Widget _responsiveApp(
    Widget screen, {
      required double textScale,
      EdgeInsets viewInsets = EdgeInsets.zero,
      EdgeInsets padding = EdgeInsets.zero,
      EdgeInsets viewPadding = EdgeInsets.zero,
    }) {
  return ScreenUtilInit(
    designSize: const Size(Constants.designWidth, Constants.designHeight),
    minTextAdapt: true,
    builder: (context, child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      builder: (context, navigator) {
        final media = MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          viewInsets: viewInsets,
          padding: padding,
          viewPadding: viewPadding,
        );
        return MediaQuery(
          data: media,
          child: AppProviders(
            dependencies: _dependencies,
            child: MultiProvider(
              providers: [
                Provider<SessionNotificationService>.value(
                  value: _responsiveSessionNotificationService,
                ),
                Provider<ScreenTimeTracker>(
                  create: (context) => ScreenTimeTracker(
                    preferences: _dependencies.preferences,
                    overlayVisibility: context.read<OverlayQueue>().visibility,
                  ),
                  dispose: (_, tracker) => tracker.dispose(),
                ),
              ],
              child: MaterialUiCompatibilityBridge(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: AppBackdrop(
                    child: navigator ?? const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      home: screen,
    ),
  );
}

class _GoalCompletionOverlayHarness extends StatefulWidget {
  const _GoalCompletionOverlayHarness({required this.event});

  final GoalCompletionEvent event;

  @override
  State<_GoalCompletionOverlayHarness> createState() =>
      _GoalCompletionOverlayHarnessState();
}

class _GoalCompletionOverlayHarnessState
    extends State<_GoalCompletionOverlayHarness> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(GoalCompleteOverlay.show(context, widget.event));
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: SizedBox.expand());
}

class _BottomSheetHarness extends StatelessWidget {
  const _BottomSheetHarness({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.94,
          ),
          child: SizedBox(
            width: MediaQuery.sizeOf(context).width,
            child: Material(
              color: Theme.of(context).colorScheme.surface,
              child: SafeArea(child: child),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _seedResponsiveAuditData() async {
  final now = _dependencies.clock.now();
  final today = DayKey.of(now);
  final yesterday = DayKey.of(now.subtract(const Duration(days: 1)));

  await HiveService.box<ProfileModel>(BoxNames.profile).put(
    Constants.singletonKey,
    ProfileModel(
      name: 'Responsive QA User',
      birthDay: DayKey.of(DateTime(now.year - 30, now.month, now.day)),
      createdAt: now.millisecondsSinceEpoch,
    ),
  );

  await HiveService.box<ProfessionModel>(BoxNames.profession).put(
    Constants.singletonKey,
    ProfessionModel(
      id: 'responsive-profession',
      name: 'Responsive QA Profession',
      createdAt: now.millisecondsSinceEpoch,
      presetTreeInitialized: true,
    ),
  );
  await HiveService.box<CharacteristicModel>(BoxNames.characteristic).put(
    'responsive-characteristic',
    const CharacteristicModel(
      id: 'responsive-characteristic',
      professionId: 'responsive-profession',
      name: 'Responsive QA Branch',
      order: 0,
    ),
  );
  await HiveService.box<SkillModel>(BoxNames.skill).putAll(<String, SkillModel>{
    'responsive-profession-skill': SkillModel.fromKind(
      id: 'responsive-profession-skill',
      kind: SkillKindEnum.profession,
      characteristicId: 'responsive-characteristic',
      name: 'Responsive QA Skill with a deliberately long title',
      order: 0,
      remainderSeconds: 0,
      customActivities: const <String>['Practice', 'Review'],
      createdAt: now.millisecondsSinceEpoch,
    ),
    'responsive-foundation-skill': SkillModel.fromKind(
      id: 'responsive-foundation-skill',
      kind: SkillKindEnum.foundation,
      systemKey: 'muscles',
      name: 'Responsive Foundation Skill',
      order: 0,
      remainderSeconds: 0,
      customActivities: const <String>['Practice'],
      createdAt: now.millisecondsSinceEpoch,
    ),
  });

  await HiveService.box<ProjectModel>(BoxNames.project).put(
    'responsive-project',
    ProjectModel(
      id: 'responsive-project',
      name: 'Responsive QA Project with a long name',
      typeKey: ProjectTypeEnum.commercial.name,
      description: 'Seed data for screen layout tests.',
      initialBudgetCents: 250000,
      createdAt: now.millisecondsSinceEpoch,
    ),
  );
  await HiveService.box<GoalModel>(BoxNames.goal).put(
    'responsive-goal',
    GoalModel(
      id: 'responsive-goal',
      name: 'Responsive QA Goal with a deliberately long title',
      description: 'Seed data for goal details layout tests.',
      startDay: yesterday,
      endDay: DayKey.shift(today, 30),
      category: 'learning',
      priorityKey: 'high',
      createdAt: now.millisecondsSinceEpoch,
    ),
  );
}

GoalCompletionEvent _sampleGoalCompletionEvent() {
  return GoalCompletionEvent(
    goal: HiveService.box<GoalModel>(BoxNames.goal).get('responsive-goal')!,
    progress: const GoalProgress(
      completedTasks: 3,
      cancelledTasks: 0,
      totalTasks: 3,
      progress: 1,
      level: 5,
    ),
    badgeUnlockedNow: true,
    badgePersisted: true,
  );
}

Future<void> _noOpSave(String _) async {}

AttentionApplyResult _sampleAttentionResult() {
  final before = 20.0;
  final after = 35.0;
  final delta = after - before;
  return AttentionApplyResult(
    before: before,
    after: after,
    appliedDelta: delta,
    isDuplicate: false,
    record: AttentionRecordModel(
      id: 'responsive-recovery-record',
      at: _dependencies.clock.now().millisecondsSinceEpoch,
      dayKey: DayKey.of(_dependencies.clock.now()),
      eventKey: AttentionEventEnum.recover.name,
      before: before,
      after: after,
      delta: delta,
      detail: 'Responsive test fixture',
      score: 82,
      operationKey: 'responsive-recovery-operation',
    ),
  );
}