import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/services/eye_break_notification_service.dart';
import 'package:life_game/core/services/screen_time_tracker.dart';

class _FakeEyeBreakNotificationService extends EyeBreakNotificationService {
  _FakeEyeBreakNotificationService({required this.dueOnConsume});

  bool dueOnConsume;
  bool recoveryDue = false;
  final Completer<void> cancelCompleter = Completer<void>();
  bool waitOnCancel = false;
  int cancelCalls = 0;
  int cancelAlarmOnlyCalls = 0;
  int ackCalls = 0;
  int showNowCalls = 0;

  int markCalls = 0;
  int recoveryMarkCalls = 0;
  int automaticAckCalls = 0;
  int automaticMarkFailuresRemaining = 0;
  int recoveryMarkFailuresRemaining = 0;
  Completer<bool>? markBreakDueCompleter;
  Completer<bool>? recoveryMarkCompleter;
  Completer<bool>? recoveryReadCompleter;
  int recoveryReadCalls = 0;

  @override
  Future<bool> markBreakDue() async {
    markCalls++;
    final completer = markBreakDueCompleter;
    final persisted = completer == null
        ? automaticMarkFailuresRemaining <= 0
        : await completer.future;
    if (automaticMarkFailuresRemaining > 0) {
      automaticMarkFailuresRemaining--;
      return false;
    }
    if (persisted) dueOnConsume = true;
    return persisted;
  }

  @override
  Future<bool> hasBreakDue() async => dueOnConsume || recoveryDue;

  @override
  Future<bool> hasAutomaticBreakDue() async => dueOnConsume;

  @override
  Future<bool> hasRecoveryBreakDue() async {
    recoveryReadCalls++;
    final completer = recoveryReadCompleter;
    return completer == null ? recoveryDue : completer.future;
  }

  @override
  Future<bool> markRecoveryBreakDue({String? sessionId, String? kind}) async {
    recoveryMarkCalls++;
    if (recoveryMarkFailuresRemaining > 0) {
      recoveryMarkFailuresRemaining--;
      return false;
    }
    final completer = recoveryMarkCompleter;
    final persisted = completer == null ? true : await completer.future;
    if (persisted) recoveryDue = true;
    return persisted;
  }

  @override
  Future<bool> ackAutomaticBreakDue() async {
    automaticAckCalls++;
    dueOnConsume = false;
    return true;
  }

  @override
  Future<void> ackBreakDue() async {
    ackCalls++;
    dueOnConsume = false;
    recoveryDue = false;
  }

  @override
  Future<bool> consumeBreakDue() async {
    final value = dueOnConsume || recoveryDue;
    dueOnConsume = false;
    recoveryDue = false;
    return value;
  }

  @override
  Future<void> cancelAlarmOnly() async {
    cancelAlarmOnlyCalls++;
    if (waitOnCancel) {
      await cancelCompleter.future;
    }
  }

  @override
  Future<void> cancel() async {
    cancelCalls++;
    if (waitOnCancel) {
      await cancelCompleter.future;
    }
  }

  @override
  Future<void> showNow({bool isRecovery = false}) async {
    showNowCalls++;
  }

  @override
  Future<void> setEnabled(bool enabled) async {
    if (!enabled) dueOnConsume = false;
  }

  @override
  Future<void> schedule({required int delaySeconds}) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'keeps break_due persisted until completeBreak() explicitly ACKs',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesManager.create();
      final notifications = _FakeEyeBreakNotificationService(
        dueOnConsume: true,
      );

      var breakTriggered = 0;
      final tracker = ScreenTimeTracker(
        preferences: prefs,
        notificationService: notifications,
      );
      final scope = tracker.watch(onBreakDue: () => breakTriggered++);
      await Future<void>.delayed(Duration.zero);

      expect(tracker.isBreakPending, isTrue);
      expect(breakTriggered, 1);
      expect(notifications.cancelAlarmOnlyCalls, 1);
      expect(notifications.ackCalls, 0);
      expect(notifications.dueOnConsume, isTrue);

      tracker.completeBreak();
      await Future<void>.delayed(Duration.zero);

      expect(notifications.ackCalls, 1);
      expect(notifications.dueOnConsume, isFalse);

      scope.dispose();
      tracker.dispose();
    },
  );

  test(
    'recovery marker write is awaited before session pause can proceed',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesManager.create();
      final notifications = _FakeEyeBreakNotificationService(
        dueOnConsume: false,
      )..recoveryMarkCompleter = Completer<bool>();
      final tracker = ScreenTimeTracker(
        preferences: prefs,
        notificationService: notifications,
      );
      final scope = tracker.watch(onBreakDue: () {});

      var owningSessionPauseStarted = false;
      final pauseOnlyAfterDurableMarker = () async {
        final persisted = await tracker
            .markPendingBreakAsInterruptedSessionRecovery();
        if (!persisted) return false;
        owningSessionPauseStarted = true;
        return true;
      };
      final pauseFlow = pauseOnlyAfterDurableMarker();
      await Future<void>.delayed(Duration.zero);
      expect(owningSessionPauseStarted, isFalse);
      expect(tracker.isBreakPending, isTrue);
      expect(notifications.recoveryDue, isFalse);

      notifications.recoveryMarkCompleter!.complete(true);
      expect(await pauseFlow, isTrue);
      expect(owningSessionPauseStarted, isTrue);
      expect(notifications.recoveryDue, isTrue);

      scope.dispose();
      tracker.dispose();
    },
  );

  test(
    'disposing tracker cancels alarm without acknowledging a pending break',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesManager.create();
      final notifications = _FakeEyeBreakNotificationService(
        dueOnConsume: true,
      );
      final tracker = ScreenTimeTracker(
        preferences: prefs,
        notificationService: notifications,
      );
      final scope = tracker.watch(onBreakDue: () {});
      await Future<void>.delayed(Duration.zero);

      expect(tracker.isBreakPending, isTrue);
      scope.dispose();
      tracker.dispose();
      await Future<void>.delayed(Duration.zero);

      expect(notifications.dueOnConsume, isTrue);
      expect(notifications.ackCalls, 0);
      expect(notifications.cancelCalls, 0);
      expect(notifications.cancelAlarmOnlyCalls, greaterThan(0));
    },
  );

  test(
    'promoting a pending break persists a distinct recovery marker',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesManager.create();
      final notifications = _FakeEyeBreakNotificationService(
        dueOnConsume: false,
      );
      final tracker = ScreenTimeTracker(
        preferences: prefs,
        notificationService: notifications,
      );
      final scope = tracker.watch(onBreakDue: () {});

      tracker.requestBreak();
      await Future<void>.delayed(Duration.zero);
      expect(notifications.dueOnConsume, isTrue);
      expect(notifications.recoveryDue, isFalse);

      await tracker.markPendingBreakAsInterruptedSessionRecovery();
      await Future<void>.delayed(Duration.zero);

      expect(notifications.recoveryDue, isTrue);
      await prefs.setEyeBreakEnabled(false);
      tracker.onEyeBreakEnabledChanged(false);
      expect(tracker.isBreakPending, isTrue);
      expect(notifications.recoveryDue, isTrue);
      expect(notifications.automaticAckCalls, 0);

      tracker.completeBreak();
      await Future<void>.delayed(Duration.zero);
      expect(notifications.recoveryDue, isFalse);

      scope.dispose();
      tracker.dispose();
    },
  );

  test(
    'disabling reminders clears only automatic due state, not recovery state',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesManager.create();
      await prefs.setEyeBreakEnabled(false);
      final notifications = _FakeEyeBreakNotificationService(dueOnConsume: true)
        ..recoveryDue = true;
      await notifications.setEnabled(false);

      var breakTriggered = 0;
      final tracker = ScreenTimeTracker(
        preferences: prefs,
        notificationService: notifications,
      );
      final scope = tracker.watch(onBreakDue: () => breakTriggered++);
      await Future<void>.delayed(Duration.zero);

      expect(notifications.dueOnConsume, isFalse);
      expect(notifications.recoveryDue, isTrue);
      expect(tracker.isBreakPending, isTrue);
      expect(breakTriggered, 1);

      tracker.completeBreak();
      await Future<void>.delayed(Duration.zero);
      expect(notifications.recoveryDue, isFalse);

      scope.dispose();
      tracker.dispose();
    },
  );

  test(
    'restores an interrupted-session break even when reminders are disabled',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesManager.create();
      await prefs.setEyeBreakEnabled(false);
      final notifications = _FakeEyeBreakNotificationService(
        dueOnConsume: false,
      )..recoveryDue = true;

      var breakTriggered = 0;
      final tracker = ScreenTimeTracker(
        preferences: prefs,
        notificationService: notifications,
      );
      final scope = tracker.watch(onBreakDue: () => breakTriggered++);
      await Future<void>.delayed(Duration.zero);

      expect(tracker.isBreakPending, isTrue);
      expect(breakTriggered, 1);
      expect(notifications.recoveryDue, isTrue);
      expect(notifications.ackCalls, 0);

      tracker.completeBreak();
      await Future<void>.delayed(Duration.zero);
      expect(notifications.recoveryDue, isFalse);

      scope.dispose();
      tracker.dispose();
    },
  );

  test(
    'recovery marker takes precedence when both native due markers exist',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesManager.create();
      await prefs.setEyeBreakEnabled(false);
      final notifications = _FakeEyeBreakNotificationService(dueOnConsume: true)
        ..recoveryDue = true;
      var callbackCount = 0;
      final tracker = ScreenTimeTracker(
        preferences: prefs,
        notificationService: notifications,
      );
      final scope = tracker.watch(onBreakDue: () => callbackCount++);
      await Future<void>.delayed(Duration.zero);

      expect(tracker.isBreakPending, isTrue);
      expect(
        tracker.breakOrigin,
        EyeBreakRequestOrigin.interruptedSessionRecovery,
      );
      expect(callbackCount, 1);
      expect(notifications.automaticAckCalls, 0);
      expect(notifications.recoveryDue, isTrue);

      tracker.completeBreak();
      await Future<void>.delayed(Duration.zero);
      expect(notifications.dueOnConsume, isFalse);
      expect(notifications.recoveryDue, isFalse);

      scope.dispose();
      tracker.dispose();
    },
  );

  test('acknowledges a stale automatic marker when reminders are disabled on restore', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await PreferencesManager.create();
    await prefs.setEyeBreakEnabled(false);
    final notifications = _FakeEyeBreakNotificationService(dueOnConsume: true);
    var callbackCount = 0;
    final tracker = ScreenTimeTracker(
      preferences: prefs,
      notificationService: notifications,
    );
    final scope = tracker.watch(onBreakDue: () => callbackCount++);
    await Future<void>.delayed(Duration.zero);

    expect(callbackCount, 0);
    expect(tracker.isBreakPending, isFalse);
    expect(notifications.dueOnConsume, isFalse);
    expect(notifications.automaticAckCalls, 1);

    scope.dispose();
    tracker.dispose();
  });

  test(
    'keeps break pending and re-notifies if backgrounded during restore cancel',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesManager.create();
      final notifications = _FakeEyeBreakNotificationService(
        dueOnConsume: false,
      );
      final tracker = ScreenTimeTracker(
        preferences: prefs,
        notificationService: notifications,
      );
      final scope = tracker.watch(onBreakDue: () {});
      await Future<void>.delayed(Duration.zero);

      tracker.didChangeAppLifecycleState(AppLifecycleState.paused);
      notifications.dueOnConsume = true;
      notifications.waitOnCancel = true;

      tracker.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await Future<void>.delayed(Duration.zero);
      tracker.didChangeAppLifecycleState(AppLifecycleState.paused);

      notifications.cancelCompleter.complete();
      await Future<void>.delayed(Duration.zero);

      expect(tracker.isBreakPending, isTrue);
      expect(notifications.showNowCalls, greaterThanOrEqualTo(1));

      scope.dispose();
      tracker.dispose();
    },
  );

  test('clears a late automatic marker write when reminders are disabled in flight', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await PreferencesManager.create();
    final notifications = _FakeEyeBreakNotificationService(dueOnConsume: false)
      ..markBreakDueCompleter = Completer<bool>();
    final tracker = ScreenTimeTracker(
      preferences: prefs,
      notificationService: notifications,
    );
    final scope = tracker.watch(onBreakDue: () {});
    await Future<void>.delayed(Duration.zero);

    tracker.requestBreak();
    await Future<void>.delayed(Duration.zero);
    expect(notifications.markCalls, 1);
    expect(tracker.isBreakPending, isTrue);

    await prefs.setEyeBreakEnabled(false);
    tracker.onEyeBreakEnabledChanged(false);
    expect(tracker.isBreakPending, isFalse);

    // Dispose after the disable ACK but before the in-flight native write
    // finishes. The late write must still be cleared because this request was
    // already cancelled; an outstanding recovery request would be preserved.
    scope.dispose();
    tracker.dispose();

    notifications.markBreakDueCompleter!.complete(true);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(notifications.dueOnConsume, isFalse);
    expect(notifications.automaticAckCalls, greaterThanOrEqualTo(2));
  });

  test(
    'does not resurrect a recovery break from a stale marker read',
    () async {
      SharedPreferences.setMockInitialValues({});
      final binding = TestWidgetsFlutterBinding.ensureInitialized();
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      final prefs = await PreferencesManager.create();
      final notifications =
          _FakeEyeBreakNotificationService(dueOnConsume: false)
            ..recoveryDue = true
            ..recoveryReadCompleter = Completer<bool>();
      final tracker = ScreenTimeTracker(
        preferences: prefs,
        notificationService: notifications,
      );
      final scope = tracker.watch(isActive: false, onBreakDue: () {});
      addTearDown(() {
        scope.dispose();
        tracker.dispose();
      });

      // Begin the native read, then finish the matching break before that read
      // returns. The delayed result represents a snapshot taken before ACK.
      tracker.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(notifications.recoveryReadCalls, 1);

      tracker.requestBreak(
        origin: EyeBreakRequestOrigin.interruptedSessionRecovery,
      );
      tracker.completeBreak();
      await Future<void>.delayed(Duration.zero);
      expect(tracker.isBreakPending, isFalse);
      expect(notifications.recoveryDue, isFalse);

      notifications.recoveryReadCompleter!.complete(true);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(tracker.isBreakPending, isFalse);
      expect(notifications.recoveryDue, isFalse);
    },
  );

  test(
    'only the latest overlapping resume restore applies the recovery marker',
    () async {
      SharedPreferences.setMockInitialValues({});
      final binding = TestWidgetsFlutterBinding.ensureInitialized();
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      final prefs = await PreferencesManager.create();
      final notifications =
          _FakeEyeBreakNotificationService(dueOnConsume: false)
            ..recoveryDue = true
            ..recoveryReadCompleter = Completer<bool>();
      var callbackCount = 0;
      final tracker = ScreenTimeTracker(
        preferences: prefs,
        notificationService: notifications,
      );
      final scope = tracker.watch(onBreakDue: () => callbackCount++);
      addTearDown(() {
        scope.dispose();
        tracker.dispose();
      });

      tracker.didChangeAppLifecycleState(AppLifecycleState.resumed);
      tracker.didChangeAppLifecycleState(AppLifecycleState.paused);
      tracker.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(notifications.recoveryReadCalls, 2);

      notifications.recoveryReadCompleter!.complete(true);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(tracker.isBreakPending, isTrue);
      expect(
        tracker.breakOrigin,
        EyeBreakRequestOrigin.interruptedSessionRecovery,
      );
      expect(callbackCount, 1);
      expect(notifications.cancelAlarmOnlyCalls, 1);
    },
  );

  test('recovery marker survives tracker disposal and is restored on cold start', () async {
    // Earlier lifecycle tests may leave the test binding paused. A cold-start
    // tracker should be created in the foreground to exercise startup restore.
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    SharedPreferences.setMockInitialValues({});
    final prefs = await PreferencesManager.create();
    await prefs.setEyeBreakEnabled(false);
    final notifications = _FakeEyeBreakNotificationService(dueOnConsume: false);

    final firstTracker = ScreenTimeTracker(
      preferences: prefs,
      notificationService: notifications,
    );
    final firstScope = firstTracker.watch(onBreakDue: () {});
    expect(
      await firstTracker.markPendingBreakAsInterruptedSessionRecovery(),
      isTrue,
    );
    expect(notifications.recoveryDue, isTrue);
    firstScope.dispose();
    firstTracker.dispose();
    await Future<void>.delayed(Duration.zero);

    var restoredBreakCount = 0;
    final restoredTracker = ScreenTimeTracker(
      preferences: prefs,
      notificationService: notifications,
    );
    final restoredScope = restoredTracker.watch(
      onBreakDue: () => restoredBreakCount++,
    );
    await Future<void>.delayed(Duration.zero);

    expect(restoredTracker.isBreakPending, isTrue);
    expect(
      restoredTracker.breakOrigin,
      EyeBreakRequestOrigin.interruptedSessionRecovery,
    );
    expect(restoredBreakCount, 1);
    expect(notifications.recoveryDue, isTrue);
    expect(notifications.ackCalls, 0);

    restoredTracker.completeBreak();
    await Future<void>.delayed(Duration.zero);
    expect(notifications.recoveryDue, isFalse);

    restoredScope.dispose();
    restoredTracker.dispose();
  });

  testWidgets(
    'retries a failed recovery marker write without authorizing pause',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesManager.create();
      final notifications = _FakeEyeBreakNotificationService(
        dueOnConsume: false,
      )..recoveryMarkFailuresRemaining = 2;
      final tracker = ScreenTimeTracker(
        preferences: prefs,
        notificationService: notifications,
      );
      final scope = tracker.watch(onBreakDue: () {});
      addTearDown(() {
        scope.dispose();
        tracker.dispose();
      });

      // The awaited, owning-session write fails. The tracker's independent
      // persistence attempt also fails and is retried after its bounded delay.
      final persisted = await tracker
          .markPendingBreakAsInterruptedSessionRecovery();
      expect(persisted, isFalse);
      expect(tracker.isBreakPending, isTrue);
      expect(
        tracker.breakOrigin,
        EyeBreakRequestOrigin.interruptedSessionRecovery,
      );
      expect(notifications.recoveryMarkCalls, 2);
      expect(notifications.recoveryDue, isFalse);

      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(notifications.recoveryMarkCalls, 3);
      expect(notifications.recoveryDue, isTrue);
    },
  );

  test(
    'keeps an in-flight recovery marker when the tracker is disposed',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesManager.create();
      final notifications = _FakeEyeBreakNotificationService(
        dueOnConsume: false,
      )..recoveryMarkCompleter = Completer<bool>();
      final firstTracker = ScreenTimeTracker(
        preferences: prefs,
        notificationService: notifications,
      );
      final firstScope = firstTracker.watch(onBreakDue: () {});

      final marking = firstTracker
          .markPendingBreakAsInterruptedSessionRecovery();
      await Future<void>.delayed(Duration.zero);
      expect(notifications.recoveryMarkCalls, 1);
      firstScope.dispose();
      firstTracker.dispose();

      notifications.recoveryMarkCompleter!.complete(true);
      expect(await marking, isTrue);
      expect(notifications.recoveryDue, isTrue);

      var restoredCount = 0;
      final restoredTracker = ScreenTimeTracker(
        preferences: prefs,
        notificationService: notifications,
      );
      final restoredScope = restoredTracker.watch(
        onBreakDue: () => restoredCount++,
      );
      await Future<void>.delayed(Duration.zero);

      expect(restoredCount, 1);
      expect(
        restoredTracker.breakOrigin,
        EyeBreakRequestOrigin.interruptedSessionRecovery,
      );
      expect(notifications.recoveryDue, isTrue);

      restoredTracker.completeBreak();
      await Future<void>.delayed(Duration.zero);
      expect(notifications.recoveryDue, isFalse);

      restoredScope.dispose();
      restoredTracker.dispose();
    },
  );

  testWidgets('completeBreak cancels a scheduled deferred callback', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await PreferencesManager.create();
    final notifications = _FakeEyeBreakNotificationService(dueOnConsume: false);
    var callbackCount = 0;
    late ScreenTimeTracker tracker;
    tracker = ScreenTimeTracker(
      preferences: prefs,
      notificationService: notifications,
    );
    final scope = tracker.watch(
      onBreakDue: () {
        callbackCount++;
        tracker.deferPendingBreak(
          retryDelay: const Duration(milliseconds: 100),
        );
      },
    );
    addTearDown(() {
      scope.dispose();
      tracker.dispose();
    });

    tracker.requestBreak();
    expect(callbackCount, 1);
    tracker.completeBreak();
    await tester.pump(const Duration(milliseconds: 150));

    expect(callbackCount, 1);
    expect(tracker.isBreakPending, isFalse);
  });

  testWidgets('retries a failed automatic marker write with bounded delay', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await PreferencesManager.create();
    final notifications = _FakeEyeBreakNotificationService(dueOnConsume: false)
      ..automaticMarkFailuresRemaining = 1;
    final tracker = ScreenTimeTracker(
      preferences: prefs,
      notificationService: notifications,
    );
    final scope = tracker.watch(onBreakDue: () {});
    addTearDown(() {
      scope.dispose();
      tracker.dispose();
    });

    tracker.requestBreak();
    await tester.pump();
    expect(notifications.markCalls, 1);
    expect(notifications.dueOnConsume, isFalse);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(notifications.markCalls, 2);
    expect(notifications.dueOnConsume, isTrue);
  });

  test(
    'deferPendingBreak with retryDelay avoids immediate re-dispatch loop',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesManager.create();
      final notifications = _FakeEyeBreakNotificationService(
        dueOnConsume: false,
      );

      var calls = 0;
      final tracker = ScreenTimeTracker(
        preferences: prefs,
        notificationService: notifications,
      );
      final scope = tracker.watch(
        onBreakDue: () {
          calls++;
          if (calls == 1) {
            tracker.deferPendingBreak(
              retryDelay: const Duration(milliseconds: 80),
            );
          }
        },
      );

      tracker.requestBreak();
      expect(calls, 1);

      scope.setActive(false);
      scope.setActive(true);
      expect(calls, 1);

      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(calls, 2);

      scope.dispose();
      tracker.dispose();
    },
  );
}
