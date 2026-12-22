import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/services/screen_time_tracker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('fires once after the configured active foreground interval', (
    tester,
  ) async {
    final preferences = await PreferencesManager.create();
    var monotonicNow = Duration.zero;
    var breakCount = 0;
    final tracker = ScreenTimeTracker(
      preferences: preferences,
      monotonicNow: () => monotonicNow,
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final scope = tracker.watch(onBreakDue: () => breakCount++);
    addTearDown(() {
      scope.dispose();
      tracker.dispose();
    });

    await tester.pump(const Duration(milliseconds: 250));
    monotonicNow = const Duration(minutes: 20);
    await tester.pump(const Duration(milliseconds: 250));

    expect(breakCount, 1);
    expect(tracker.isBreakPending, isTrue);
    expect(tracker.isTracking, isFalse);

    // Ticks while the break is pending cannot enqueue duplicate overlays.
    await tester.pump(const Duration(seconds: 2));
    expect(breakCount, 1);

    tracker.completeBreak();
    expect(tracker.isBreakPending, isFalse);
    expect(tracker.isTracking, isTrue);
  });

  testWidgets('timer-triggered breaks advance the break generation', (
    tester,
  ) async {
    final preferences = await PreferencesManager.create();
    await preferences.setEyeBreakEveryMinutes(15);
    var monotonicNow = Duration.zero;
    final tracker = ScreenTimeTracker(
      preferences: preferences,
      monotonicNow: () => monotonicNow,
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final scope = tracker.watch(onBreakDue: () {});
    addTearDown(() {
      scope.dispose();
      tracker.dispose();
    });

    final previousGeneration = tracker.breakGeneration;
    monotonicNow = const Duration(minutes: 15);
    await tester.pump(const Duration(milliseconds: 250));

    expect(tracker.isBreakPending, isTrue);
    expect(tracker.breakGeneration, greaterThan(previousGeneration));
  });

  testWidgets('inactive screens do not accrue time before becoming active', (
    tester,
  ) async {
    final preferences = await PreferencesManager.create();
    var monotonicNow = Duration.zero;
    var breakCount = 0;
    final tracker = ScreenTimeTracker(
      preferences: preferences,
      monotonicNow: () => monotonicNow,
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final scope = tracker.watch(
      isActive: false,
      onBreakDue: () => breakCount++,
    );
    addTearDown(() {
      scope.dispose();
      tracker.dispose();
    });

    monotonicNow = const Duration(hours: 2);
    await tester.pump(const Duration(seconds: 1));
    expect(breakCount, 0);
    expect(tracker.activeSeconds, 0);

    scope.setActive(true);
    monotonicNow += const Duration(minutes: 19, seconds: 59);
    await tester.pump(const Duration(milliseconds: 250));
    expect(breakCount, 0);

    monotonicNow += const Duration(seconds: 1);
    await tester.pump(const Duration(milliseconds: 250));
    expect(breakCount, 1);
  });

  testWidgets('background time does not contribute to the break interval', (
    tester,
  ) async {
    final preferences = await PreferencesManager.create();
    var monotonicNow = Duration.zero;
    var breakCount = 0;
    final tracker = ScreenTimeTracker(
      preferences: preferences,
      monotonicNow: () => monotonicNow,
      restResetThreshold: const Duration(hours: 4),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final scope = tracker.watch(onBreakDue: () => breakCount++);
    addTearDown(() {
      scope.dispose();
      tracker.dispose();
    });

    await tester.pump(const Duration(milliseconds: 250));
    monotonicNow = const Duration(minutes: 10);
    await tester.pump(const Duration(milliseconds: 250));
    expect(tracker.activeSeconds, 600);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    monotonicNow += const Duration(hours: 3);
    await tester.pump(const Duration(seconds: 1));
    expect(tracker.activeSeconds, 600);
    expect(breakCount, 0);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    monotonicNow += const Duration(minutes: 9, seconds: 59);
    await tester.pump(const Duration(milliseconds: 250));
    expect(breakCount, 0);

    monotonicNow += const Duration(seconds: 1);
    await tester.pump(const Duration(milliseconds: 250));
    expect(breakCount, 1);
  });

  testWidgets('hidden lifecycle state pauses screen-time accumulation', (
    tester,
  ) async {
    final preferences = await PreferencesManager.create();
    var monotonicNow = Duration.zero;
    var breakCount = 0;
    final tracker = ScreenTimeTracker(
      preferences: preferences,
      monotonicNow: () => monotonicNow,
      restResetThreshold: const Duration(hours: 4),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final scope = tracker.watch(onBreakDue: () => breakCount++);
    addTearDown(() {
      scope.dispose();
      tracker.dispose();
    });

    monotonicNow = const Duration(minutes: 5);
    await tester.pump(const Duration(milliseconds: 250));
    expect(tracker.activeSeconds, 300);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    monotonicNow += const Duration(hours: 2);
    await tester.pump(const Duration(seconds: 1));
    expect(tracker.activeSeconds, 300);
    expect(breakCount, 0);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    monotonicNow += const Duration(minutes: 14, seconds: 59);
    await tester.pump(const Duration(milliseconds: 250));
    expect(breakCount, 0);

    monotonicNow += const Duration(seconds: 1);
    await tester.pump(const Duration(milliseconds: 250));
    expect(breakCount, 1);
  });

  testWidgets('root overlays pause eligible screen time until dismissed', (
    tester,
  ) async {
    final preferences = await PreferencesManager.create();
    final overlayVisibility = ValueNotifier<bool>(false);
    var monotonicNow = Duration.zero;
    var breakCount = 0;
    final tracker = ScreenTimeTracker(
      preferences: preferences,
      overlayVisibility: overlayVisibility,
      monotonicNow: () => monotonicNow,
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final scope = tracker.watch(onBreakDue: () => breakCount++);
    addTearDown(() {
      scope.dispose();
      tracker.dispose();
      overlayVisibility.dispose();
    });

    monotonicNow = const Duration(minutes: 10);
    await tester.pump(const Duration(milliseconds: 250));
    expect(tracker.activeSeconds, 600);

    overlayVisibility.value = true;
    monotonicNow += const Duration(minutes: 5);
    await tester.pump(const Duration(seconds: 1));
    expect(tracker.activeSeconds, 600);
    expect(breakCount, 0);

    overlayVisibility.value = false;
    monotonicNow += const Duration(minutes: 9, seconds: 59);
    await tester.pump(const Duration(milliseconds: 250));
    expect(breakCount, 0);

    monotonicNow += const Duration(seconds: 1);
    await tester.pump(const Duration(milliseconds: 250));
    expect(breakCount, 1);
  });

  testWidgets('a restored pending break waits until the app resumes', (
    tester,
  ) async {
    final preferences = await PreferencesManager.create();
    var monotonicNow = Duration.zero;
    var breakCount = 0;
    final tracker = ScreenTimeTracker(
      preferences: preferences,
      monotonicNow: () => monotonicNow,
      restResetThreshold: const Duration(minutes: 10),
    );
    final scope = tracker.watch(onBreakDue: () => breakCount++);
    addTearDown(() {
      scope.dispose();
      tracker.dispose();
    });

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tracker.requestBreak();
    expect(tracker.isBreakPending, isTrue);
    expect(breakCount, 0);

    monotonicNow = const Duration(minutes: 5);
    await tester.pump(const Duration(seconds: 1));
    expect(breakCount, 0);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(breakCount, 1);
    expect(tracker.isBreakPending, isTrue);
  });

  testWidgets(
    'disabled eye-break reminders do not fire and re-enable starts a fresh interval',
    (tester) async {
      final preferences = await PreferencesManager.create();
      await preferences.setEyeBreakEveryMinutes(15);
      await preferences.setEyeBreakEnabled(false);
      var monotonicNow = Duration.zero;
      var breakCount = 0;
      final tracker = ScreenTimeTracker(
        preferences: preferences,
        monotonicNow: () => monotonicNow,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final scope = tracker.watch(onBreakDue: () => breakCount++);
      addTearDown(() {
        scope.dispose();
        tracker.dispose();
      });

      await tester.pump(const Duration(milliseconds: 250));
      expect(tracker.isTracking, isFalse);
      monotonicNow = const Duration(minutes: 20);
      await tester.pump(const Duration(milliseconds: 250));
      expect(breakCount, 0);

      await preferences.setEyeBreakEnabled(true);
      expect(tracker.isTracking, isTrue);
      monotonicNow = const Duration(minutes: 34, seconds: 59);
      await tester.pump(const Duration(milliseconds: 250));
      expect(breakCount, 0);

      monotonicNow = const Duration(minutes: 35);
      await tester.pump(const Duration(milliseconds: 250));
      expect(breakCount, 1);
    },
  );

  testWidgets(
    'explicit recovery can still present an interrupted break when reminders are disabled',
    (tester) async {
      final preferences = await PreferencesManager.create();
      await preferences.setEyeBreakEnabled(false);
      var breakCount = 0;
      final tracker = ScreenTimeTracker(preferences: preferences);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final scope = tracker.watch(onBreakDue: () => breakCount++);
      addTearDown(() {
        scope.dispose();
        tracker.dispose();
      });

      tracker.requestBreak(
        origin: EyeBreakRequestOrigin.interruptedSessionRecovery,
      );

      expect(breakCount, 1);
      expect(tracker.isBreakPending, isTrue);
    },
  );

  testWidgets('disabling an automatic break invalidates its async generation', (
    tester,
  ) async {
    final preferences = await PreferencesManager.create();
    var breakCount = 0;
    final tracker = ScreenTimeTracker(preferences: preferences);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final scope = tracker.watch(onBreakDue: () => breakCount++);
    addTearDown(() {
      scope.dispose();
      tracker.dispose();
    });

    tracker.requestBreak();
    final generation = tracker.breakGeneration;
    expect(tracker.isBreakCurrent(generation), isTrue);
    expect(breakCount, 1);

    await preferences.setEyeBreakEnabled(false);
    tracker.onEyeBreakEnabledChanged(false);

    expect(tracker.isBreakPending, isFalse);
    expect(tracker.isBreakCurrent(generation), isFalse);
  });

  testWidgets('automatic reminders are ignored when reminders are disabled', (
    tester,
  ) async {
    final preferences = await PreferencesManager.create();
    await preferences.setEyeBreakEnabled(false);
    var breakCount = 0;
    final tracker = ScreenTimeTracker(preferences: preferences);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final scope = tracker.watch(onBreakDue: () => breakCount++);
    addTearDown(() {
      scope.dispose();
      tracker.dispose();
    });

    tracker.requestBreak();

    expect(breakCount, 0);
    expect(tracker.isBreakPending, isFalse);
  });

  testWidgets('disabling reminders clears automatic pending breaks', (
    tester,
  ) async {
    final preferences = await PreferencesManager.create();
    var breakCount = 0;
    final tracker = ScreenTimeTracker(preferences: preferences);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final scope = tracker.watch(onBreakDue: () => breakCount++);
    addTearDown(() {
      scope.dispose();
      tracker.dispose();
    });

    tracker.requestBreak();
    expect(breakCount, 1);
    expect(tracker.isBreakPending, isTrue);

    await preferences.setEyeBreakEnabled(false);
    tracker.onEyeBreakEnabledChanged(false);

    expect(tracker.isBreakPending, isFalse);
  });

  testWidgets('disabling reminders preserves interrupted-session recovery', (
    tester,
  ) async {
    final preferences = await PreferencesManager.create();
    await preferences.setEyeBreakEnabled(false);
    var breakCount = 0;
    final tracker = ScreenTimeTracker(preferences: preferences);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final scope = tracker.watch(onBreakDue: () => breakCount++);
    addTearDown(() {
      scope.dispose();
      tracker.dispose();
    });

    tracker.requestBreak(
      origin: EyeBreakRequestOrigin.interruptedSessionRecovery,
    );
    final recoveryGeneration = tracker.breakGeneration;
    // A later generic request must not downgrade the recovery obligation.
    tracker.requestBreak();
    tracker.onEyeBreakEnabledChanged(false);

    expect(breakCount, 1);
    expect(tracker.isBreakPending, isTrue);
    expect(tracker.isBreakCurrent(recoveryGeneration), isTrue);

    tracker.completeBreak();
    expect(tracker.isBreakCurrent(recoveryGeneration), isFalse);
  });

  testWidgets(
    'an automatic break is retained after its owner persists a pause',
    (tester) async {
      final preferences = await PreferencesManager.create();
      var breakCount = 0;
      final tracker = ScreenTimeTracker(preferences: preferences);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final scope = tracker.watch(onBreakDue: () => breakCount++);
      addTearDown(() {
        scope.dispose();
        tracker.dispose();
      });

      tracker.requestBreak();
      expect(breakCount, 1);
      await tracker.markPendingBreakAsInterruptedSessionRecovery();

      await preferences.setEyeBreakEnabled(false);
      tracker.onEyeBreakEnabledChanged(false);

      expect(tracker.isBreakPending, isTrue);
      expect(breakCount, 1);
    },
  );

  testWidgets(
    'changing the eye-break interval applies to the running interval',
    (tester) async {
      final preferences = await PreferencesManager.create();
      await preferences.setEyeBreakEveryMinutes(30);
      var monotonicNow = Duration.zero;
      var breakCount = 0;
      final tracker = ScreenTimeTracker(
        preferences: preferences,
        monotonicNow: () => monotonicNow,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final scope = tracker.watch(onBreakDue: () => breakCount++);
      addTearDown(() {
        scope.dispose();
        tracker.dispose();
      });

      monotonicNow = const Duration(minutes: 14, seconds: 59);
      await tester.pump(const Duration(milliseconds: 250));
      expect(breakCount, 0);

      // Settings are read on each tracker tick, so the new interval is effective
      // for the interval already in progress rather than the next one only.
      await preferences.setEyeBreakEveryMinutes(15);
      monotonicNow = const Duration(minutes: 15);
      await tester.pump(const Duration(milliseconds: 250));

      expect(breakCount, 1);
      expect(tracker.isBreakPending, isTrue);
    },
  );

  testWidgets(
    'a pending break can be deferred and claimed after a modal closes',
    (tester) async {
      final preferences = await PreferencesManager.create();
      var breakCount = 0;
      final tracker = ScreenTimeTracker(preferences: preferences);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final scope = tracker.watch(onBreakDue: () => breakCount++);
      addTearDown(() {
        scope.dispose();
        tracker.dispose();
      });

      tracker.requestBreak();
      expect(breakCount, 1);
      expect(tracker.isBreakPending, isTrue);

      // Mirrors the route declining to present an overlay while a transaction
      // sheet owns the Navigator. The pending break must remain available.
      scope.setActive(false);
      tracker.deferPendingBreak();
      scope.setActive(true);

      expect(breakCount, 2);
      expect(tracker.isBreakPending, isTrue);
    },
  );

  testWidgets('a pending break is delivered to the next active screen owner', (
    tester,
  ) async {
    final preferences = await PreferencesManager.create();
    var firstOwnerBreaks = 0;
    var secondOwnerBreaks = 0;
    final tracker = ScreenTimeTracker(preferences: preferences);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tracker.requestBreak();

    final firstOwner = tracker.watch(
      isActive: false,
      onBreakDue: () => firstOwnerBreaks++,
    );
    firstOwner.dispose();
    final secondOwner = tracker.watch(onBreakDue: () => secondOwnerBreaks++);
    addTearDown(() {
      secondOwner.dispose();
      tracker.dispose();
    });

    expect(firstOwnerBreaks, 0);
    expect(secondOwnerBreaks, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    expect(firstOwnerBreaks, 0);
    expect(secondOwnerBreaks, 1);
    expect(tracker.isBreakPending, isTrue);
  });

  testWidgets(
    'an initially inactive scope can safely deactivate in its restored callback',
    (tester) async {
      final preferences = await PreferencesManager.create();
      final tracker = ScreenTimeTracker(preferences: preferences);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      tracker.requestBreak();
      var callbackCount = 0;
      late ScreenTimeScope scope;
      scope = tracker.watch(
        isActive: false,
        onBreakDue: () {
          callbackCount++;
          scope.setActive(false);
        },
      );
      addTearDown(() {
        scope.dispose();
        tracker.dispose();
      });

      // Activation dispatches synchronously, but only after assignment above.
      scope.setActive(true);

      expect(callbackCount, 1);
      expect(tracker.isBreakPending, isTrue);
      expect(tracker.isTracking, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'modal interaction pauses and resumes the same screen-time interval',
    (tester) async {
      final preferences = await PreferencesManager.create();
      var monotonicNow = Duration.zero;
      var breakCount = 0;
      final tracker = ScreenTimeTracker(
        preferences: preferences,
        monotonicNow: () => monotonicNow,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final scope = tracker.watch(onBreakDue: () => breakCount++);
      addTearDown(() {
        scope.dispose();
        tracker.dispose();
      });

      monotonicNow = const Duration(minutes: 10);
      await tester.pump(const Duration(milliseconds: 250));
      expect(tracker.activeSeconds, 600);

      // Mirrors ProjectScreen while TransactionSheet is open.
      scope.setActive(false);
      monotonicNow += const Duration(minutes: 30);
      await tester.pump(const Duration(seconds: 1));
      expect(tracker.activeSeconds, 600);
      expect(breakCount, 0);

      scope.setActive(true);
      monotonicNow += const Duration(minutes: 9, seconds: 59);
      await tester.pump(const Duration(milliseconds: 250));
      expect(breakCount, 0);

      monotonicNow += const Duration(seconds: 1);
      await tester.pump(const Duration(milliseconds: 250));
      expect(breakCount, 1);
    },
  );
}
