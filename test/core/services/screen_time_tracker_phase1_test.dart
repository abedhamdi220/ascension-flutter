import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/services/eye_break_notification_service.dart';
import 'package:life_game/core/services/screen_time_tracker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.example.game/eye_break_phase1_test');
  late List<MethodCall> calls;
  late EyeBreakNotificationService notifications;
  late bool nativeRecoveryDue;
  late String? nativeRecoverySessionId;
  late bool nativeAutomaticDue;
  Completer<bool>? recoveryReadCompleter;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    calls = <MethodCall>[];
    nativeRecoveryDue = false;
    nativeRecoverySessionId = null;
    nativeAutomaticDue = false;
    recoveryReadCompleter = null;
    notifications = EyeBreakNotificationService(channel: channel);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return switch (call.method) {
            'hasRecoveryBreakDue' =>
              recoveryReadCompleter != null
                  ? await recoveryReadCompleter!.future
                  : nativeRecoveryDue,
            'getRecoverySessionId' => nativeRecoverySessionId,
            'hasAutomaticBreakDue' => nativeAutomaticDue,
            'markRecoveryBreakDue' => () {
              nativeRecoveryDue = true;
              final args = call.arguments as Map<dynamic, dynamic>?;
              nativeRecoverySessionId = args?['sessionId'] as String?;
              return true;
            }(),
            'clearRecoveryBreakDue' => () {
              final args = call.arguments as Map<dynamic, dynamic>?;
              final expected = args?['sessionId'] as String?;
              if (expected != null &&
                  nativeRecoverySessionId != null &&
                  expected != nativeRecoverySessionId) {
                return false;
              }
              nativeRecoveryDue = false;
              nativeRecoverySessionId = null;
              return true;
            }(),
            'ackAutomaticBreakDue' => () {
              nativeAutomaticDue = false;
              return true;
            }(),
            'markBreakDue' => () {
              nativeAutomaticDue = true;
              return true;
            }(),
            _ => null,
          };
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('does not emit showNow on background exit without active scope', (
    tester,
  ) async {
    final preferences = await PreferencesManager.create();
    final tracker = ScreenTimeTracker(
      preferences: preferences,
      notificationService: notifications,
    );
    addTearDown(tracker.dispose);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    tracker.requestBreak(origin: EyeBreakRequestOrigin.automaticReminder);
    calls.clear();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();

    expect(calls.where((c) => c.method == 'showNow'), isEmpty);
  });

  testWidgets('emits showNow on background exit when overlay is suspended', (
    tester,
  ) async {
    final preferences = await PreferencesManager.create();
    final overlayVisible = ValueNotifier<bool>(true);
    final tracker = ScreenTimeTracker(
      preferences: preferences,
      overlayVisibility: overlayVisible,
      notificationService: notifications,
    );
    addTearDown(() {
      tracker.dispose();
      overlayVisible.dispose();
    });

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    tracker.requestBreak(origin: EyeBreakRequestOrigin.automaticReminder);
    calls.clear();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();

    expect(calls.where((c) => c.method == 'showNow'), hasLength(1));
  });

  testWidgets(
    'schedules remaining seconds on background exit with active scope',
    (tester) async {
      final preferences = await PreferencesManager.create();
      var monotonicNow = Duration.zero;
      final tracker = ScreenTimeTracker(
        preferences: preferences,
        monotonicNow: () => monotonicNow,
        notificationService: notifications,
      );
      final scope = tracker.watch(onBreakDue: () {});
      addTearDown(() {
        scope.dispose();
        tracker.dispose();
      });

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      monotonicNow = const Duration(minutes: 5);
      await tester.pump(const Duration(milliseconds: 250));
      calls.clear();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();

      final scheduled = calls.where((c) => c.method == 'schedule').toList();
      expect(scheduled, hasLength(1));
      expect((scheduled.single.arguments as Map)['delaySeconds'], 900);
    },
  );

  testWidgets('does not schedule alarm when reminders are disabled', (
    tester,
  ) async {
    final preferences = await PreferencesManager.create();
    await preferences.setEyeBreakEnabled(false);
    final tracker = ScreenTimeTracker(
      preferences: preferences,
      notificationService: notifications,
    );
    final scope = tracker.watch(onBreakDue: () {});
    addTearDown(() {
      scope.dispose();
      tracker.dispose();
    });

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    calls.clear();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();

    expect(calls.where((c) => c.method == 'schedule'), isEmpty);
    expect(calls.where((c) => c.method == 'showNow'), isEmpty);
  });

  testWidgets('transient inactive state does not trigger showNow or schedule', (
    tester,
  ) async {
    final preferences = await PreferencesManager.create();
    final tracker = ScreenTimeTracker(
      preferences: preferences,
      notificationService: notifications,
    );
    final scope = tracker.watch(onBreakDue: () {});
    addTearDown(() {
      scope.dispose();
      tracker.dispose();
    });

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    calls.clear();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();

    expect(calls.where((c) => c.method == 'showNow'), isEmpty);
    expect(calls.where((c) => c.method == 'schedule'), isEmpty);
  });

  testWidgets('short absence below threshold preserves activeSeconds', (
    tester,
  ) async {
    final preferences = await PreferencesManager.create();
    var monotonicNow = Duration.zero;
    final tracker = ScreenTimeTracker(
      preferences: preferences,
      monotonicNow: () => monotonicNow,
      notificationService: notifications,
    );
    final scope = tracker.watch(onBreakDue: () {});
    addTearDown(() {
      scope.dispose();
      tracker.dispose();
    });

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    monotonicNow = const Duration(minutes: 10);
    await tester.pump(const Duration(milliseconds: 250));
    expect(tracker.activeSeconds, 600);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    monotonicNow += const Duration(seconds: 90);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(tracker.activeSeconds, 600);
  });

  testWidgets(
    'long absence clears automatic pending break and notification but preserves recovery break',
    (tester) async {
      final preferences = await PreferencesManager.create();
      var monotonicNow = Duration.zero;
      final tracker = ScreenTimeTracker(
        preferences: preferences,
        monotonicNow: () => monotonicNow,
        notificationService: notifications,
      );
      final scope = tracker.watch(onBreakDue: () {});
      addTearDown(() {
        scope.dispose();
        tracker.dispose();
      });

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      tracker.requestBreak(origin: EyeBreakRequestOrigin.automaticReminder);
      expect(tracker.isBreakPending, isTrue);
      calls.clear();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      monotonicNow += const Duration(minutes: 3);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      expect(tracker.isBreakPending, isFalse);
      expect(tracker.activeSeconds, 0);
      expect(calls.any((c) => c.method == 'ackAutomaticBreakDue'), isTrue);
      expect(calls.any((c) => c.method == 'cancelNotification'), isTrue);

      await tracker.markPendingBreakAsInterruptedSessionRecovery(
        sessionId: 'sess-123',
        kind: 'skill',
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      monotonicNow += const Duration(hours: 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      expect(tracker.isBreakPending, isTrue);
      expect(
        tracker.breakOrigin,
        EyeBreakRequestOrigin.interruptedSessionRecovery,
      );
    },
  );

  testWidgets(
    'background exit supersedes in-flight restore so alarm is not cancelled',
    (tester) async {
      final preferences = await PreferencesManager.create();
      recoveryReadCompleter = Completer<bool>();
      final tracker = ScreenTimeTracker(
        preferences: preferences,
        notificationService: notifications,
      );
      final scope = tracker.watch(onBreakDue: () {});
      addTearDown(() {
        scope.dispose();
        tracker.dispose();
      });

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      calls.clear();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      recoveryReadCompleter!.complete(false);
      await tester.pump();

      expect(calls.any((c) => c.method == 'schedule'), isTrue);
      expect(calls.any((c) => c.method == 'cancelAlarmOnly'), isFalse);
    },
  );

  testWidgets('recovery showNow fires even when eyeBreakEnabled is false', (
    tester,
  ) async {
    final preferences = await PreferencesManager.create();
    await preferences.setEyeBreakEnabled(false);
    final tracker = ScreenTimeTracker(
      preferences: preferences,
      notificationService: notifications,
    );
    final scope = tracker.watch(onBreakDue: () {});
    addTearDown(() {
      scope.dispose();
      tracker.dispose();
    });

    await tracker.markPendingBreakAsInterruptedSessionRecovery(
      sessionId: 'sess-rec',
      kind: 'spend',
    );
    calls.clear();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();

    final showCalls = calls.where((c) => c.method == 'showNow').toList();
    expect(showCalls, hasLength(1));
    expect(showCalls.single.arguments, {'isRecovery': true});
  });

  testWidgets('clearRecoveryBreak clears matching or legacy markers only', (
    tester,
  ) async {
    final preferences = await PreferencesManager.create();
    final tracker = ScreenTimeTracker(
      preferences: preferences,
      notificationService: notifications,
    );
    final scope = tracker.watch(onBreakDue: () {});
    addTearDown(() {
      scope.dispose();
      tracker.dispose();
    });

    await tracker.markPendingBreakAsInterruptedSessionRecovery(
      sessionId: 'sess-abc',
      kind: 'skill',
    );
    expect(nativeRecoveryDue, isTrue);
    expect(nativeRecoverySessionId, 'sess-abc');

    await tracker.clearRecoveryBreak(sessionId: 'sess-other');
    expect(nativeRecoveryDue, isTrue);
    expect(tracker.isBreakPending, isTrue);

    await tracker.clearRecoveryBreak(sessionId: 'sess-abc');
    expect(nativeRecoveryDue, isFalse);
    expect(tracker.isBreakPending, isFalse);
    expect(calls.any((c) => c.method == 'cancelNotification'), isTrue);

    // Legacy boolean marker without sessionId must also be clearable.
    await tracker.markPendingBreakAsInterruptedSessionRecovery();
    expect(nativeRecoveryDue, isTrue);
    expect(nativeRecoverySessionId, isNull);
    await tracker.clearRecoveryBreak(sessionId: 'any-session');
    expect(nativeRecoveryDue, isFalse);
    expect(tracker.isBreakPending, isFalse);
  });

  test(
    'MissingPluginException returns false for markRecoveryBreakDue',
    () async {
      const missingChannel = MethodChannel(
        'com.example.game/missing_plugin_test',
      );
      final missingService = const EyeBreakNotificationService(
        channel: missingChannel,
      );
      expect(
        await missingService.markRecoveryBreakDue(sessionId: 'x'),
        isFalse,
      );
    },
  );
}
