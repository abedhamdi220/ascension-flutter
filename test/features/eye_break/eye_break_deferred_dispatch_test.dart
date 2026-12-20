import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/services/overlay_queue.dart';
import 'package:life_game/core/services/screen_time_tracker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'a deferred eye break is dispatched once, then claimed after the modal closes',
    (tester) async {
      final preferences = await PreferencesManager.create();
      final tracker = ScreenTimeTracker(preferences: preferences);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      var transactionSheetOpen = true;
      var callbackCount = 0;
      final scope = tracker.watch(
        onBreakDue: () {
          callbackCount++;
          if (transactionSheetOpen) {
            tracker.deferPendingBreak();
          }
        },
      );

      addTearDown(() {
        scope.dispose();
        tracker.dispose();
      });

      // Mirrors ProjectScreen: the break callback can race with the opening
      // of TransactionSheet and defer presentation while the sheet owns the
      // route. It must not be called twice in this same dispatch pass.
      tracker.requestBreak();

      expect(callbackCount, 1);
      expect(tracker.isBreakPending, isTrue);
      expect(tracker.isTracking, isFalse);

      // The transaction sheet owns the screen, so screen-time scope is
      // inactive until its finally block reactivates the route.
      scope.setActive(false);
      transactionSheetOpen = false;
      scope.setActive(true);

      // Reactivation claims the still-pending break exactly once.
      expect(callbackCount, 2);
      expect(tracker.isBreakPending, isTrue);

      tracker.completeBreak();
      expect(tracker.isBreakPending, isFalse);
    },
  );

  testWidgets(
    'a pending break restored before its owner exists is dispatched once when watched',
    (tester) async {
      final preferences = await PreferencesManager.create();
      final tracker = ScreenTimeTracker(preferences: preferences);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

      tracker.requestBreak();
      expect(tracker.isBreakPending, isTrue);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      var callbackCount = 0;
      final scope = tracker.watch(
        onBreakDue: () {
          callbackCount++;
          tracker.deferPendingBreak();
        },
      );
      addTearDown(() {
        scope.dispose();
        tracker.dispose();
      });

      expect(callbackCount, 1);
      expect(tracker.isBreakPending, isTrue);

      tracker.completeBreak();
      expect(tracker.isBreakPending, isFalse);
    },
  );

  testWidgets(
    'reactivating a deferred owner does not dispatch the same break twice',
    (tester) async {
      final preferences = await PreferencesManager.create();
      final tracker = ScreenTimeTracker(preferences: preferences);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

      tracker.requestBreak();
      var callbackCount = 0;
      final scope = tracker.watch(
        isActive: false,
        onBreakDue: () {
          callbackCount++;
          tracker.deferPendingBreak();
        },
      );
      addTearDown(() {
        scope.dispose();
        tracker.dispose();
      });

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      scope.setActive(true);
      expect(callbackCount, 1);

      // The pending break stays deferred until the owner is active again.
      scope.setActive(false);
      scope.setActive(true);
      expect(callbackCount, 2);
      expect(tracker.isBreakPending, isTrue);

      tracker.completeBreak();
      expect(tracker.isBreakPending, isFalse);
    },
  );

  testWidgets(
    'screen-time tracking stays suspended until the queued eye break finishes',
    (tester) async {
      final preferences = await PreferencesManager.create();
      final queue = OverlayQueue();
      var monotonicNow = Duration.zero;
      final overlayCompleter = Completer<bool?>();
      var breakCount = 0;
      final tracker = ScreenTimeTracker(
        preferences: preferences,
        overlayVisibility: queue.visibility,
        monotonicNow: () => monotonicNow,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final scope = tracker.watch(
        onBreakDue: () {
          breakCount++;
          final presentation = queue.enqueue<bool>(
            () => overlayCompleter.future,
            priority: true,
          );
          unawaited(presentation.then((_) => tracker.completeBreak()));
        },
      );

      addTearDown(() {
        scope.dispose();
        tracker.dispose();
        queue.dispose();
      });

      monotonicNow = const Duration(minutes: 20);
      await tester.pump(const Duration(milliseconds: 250));

      expect(breakCount, 1);
      expect(queue.isVisible, isTrue);
      expect(tracker.isBreakPending, isTrue);
      expect(tracker.isTracking, isFalse);
      expect(tracker.activeSeconds, 1200);

      // Simulate the app returning much later while the Eye Break route is
      // still active. Neither the queued overlay nor the pending break may
      // count this as eligible work time.
      monotonicNow += const Duration(hours: 1);
      await tester.pump(const Duration(milliseconds: 250));
      expect(tracker.activeSeconds, 1200);
      expect(breakCount, 1);

      overlayCompleter.complete(true);
      await tester.pump();
      await tester.pump();

      expect(queue.isVisible, isFalse);
      expect(tracker.isBreakPending, isFalse);
      expect(tracker.isTracking, isTrue);
      expect(tracker.activeSeconds, 0);
    },
  );
}
