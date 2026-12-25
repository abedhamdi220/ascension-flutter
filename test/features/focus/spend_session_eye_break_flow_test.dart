import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/data/repositories/attention_repository.dart';
import 'package:life_game/core/data/repositories/progress_repository.dart';
import 'package:life_game/core/data/repositories/spend_item_repository.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/attention_record_model.dart';
import 'package:life_game/core/models/progress_model.dart';
import 'package:life_game/core/models/spend_item_model.dart';
import 'package:life_game/core/services/attention_service.dart';
import 'package:life_game/core/services/screen_time_tracker.dart';
import 'package:life_game/core/services/wakelock_service.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:life_game/features/focus/presentation/screens/spend_session_screen.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDirectory;
  late Box<SpendItemModel> spendBox;
  late Box<ProgressModel> progressBox;
  late Box<AttentionRecordModel> attentionBox;
  late SpendItemRepository spendRepository;
  late PreferencesManager preferences;
  late FocusController controller;
  late GuardedClock clock;
  late _ControlledEyeBreakPresenter eyeBreakPresenter;
  late ScreenTimeTracker tracker;
  late WakelockService wakelockService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-spend-eye-break-',
    );
    Hive.init(tempDirectory.path);

    if (!Hive.isAdapterRegistered(HiveTypeIds.spendItem)) {
      Hive.registerAdapter(SpendItemModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.progress)) {
      Hive.registerAdapter(ProgressModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.attentionRecord)) {
      Hive.registerAdapter(AttentionRecordModelAdapter());
    }

    spendBox = await Hive.openBox<SpendItemModel>(BoxNames.spendItem);
    progressBox = await Hive.openBox<ProgressModel>(BoxNames.progress);
    attentionBox = await Hive.openBox<AttentionRecordModel>(
      BoxNames.attentionLog,
    );
    spendRepository = SpendItemRepository(spendBox);
    final progressRepository = ProgressRepository(progressBox);
    final attentionRepository = AttentionRepository(attentionBox);
    final manualClock = ManualClock(DateTime.utc(2026, 12, 22, 8));
    clock = GuardedClock(manualClock);
    final idGenerator = IdGenerator(clock: clock, random: Random(17));
    preferences = PreferencesManager(await SharedPreferences.getInstance());
    final attentionService = AttentionService(
      progressRepository: progressRepository,
      attentionRepository: attentionRepository,
      preferences: preferences,
      clock: clock,
      idGenerator: idGenerator,
    );

    controller = FocusController(
      attentionService: attentionService,
      attentionRepository: attentionRepository,
      progressRepository: progressRepository,
      spendItemRepository: spendRepository,
      preferences: preferences,
      clock: clock,
      idGenerator: idGenerator,
    );

    eyeBreakPresenter = _ControlledEyeBreakPresenter();
    wakelockService = WakelockService(
      enable: () async {},
      disable: () async {},
    );
    tracker = ScreenTimeTracker(
      preferences: preferences,
      overlayVisibility: eyeBreakPresenter.visibility,
    );
  });

  testWidgets(
    'successful Eye Break resumes the same Spend session and completes the request',
    (tester) async {
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        tracker.dispose();
        eyeBreakPresenter.dispose();
        controller.dispose();
        await tester.runAsync(() async {
          await Hive.close();
          await tempDirectory.delete(recursive: true);
        });
      });
      await tester.runAsync(() async {
        await _startSession(spendRepository, controller, id: 'reading');
      });
      final originalSessionId = controller.activeSpendSession!.id;
      await _mountSpendScreen(
        tester,
        controller,
        clock,
        tracker,
        eyeBreakPresenter,
        wakelockService,
      );

      await _requestBreakAndWaitForOverlay(tester, tracker, eyeBreakPresenter);
      expect(eyeBreakPresenter.returnLabel, 'Test reading');
      expect(eyeBreakPresenter.receivedWakelockService, same(wakelockService));

      expect(controller.activeSpendSession!.id, originalSessionId);
      expect(controller.activeSpendSession!.isPaused, isTrue);
      expect(
        controller.activeSpendSession!.pauseReason,
        SpendPauseReason.eyeBreak,
      );

      eyeBreakPresenter.result.complete(true);
      await _waitForAsyncState(
        tester,
        () =>
            !tracker.isBreakPending &&
            controller.activeSpendSession?.isPaused == false,
        reason: 'The successful Eye Break should resume and complete.',
      );

      expect(controller.activeSpendSession!.id, originalSessionId);
      expect(controller.activeSpendSession!.isPaused, isFalse);
      expect(tracker.isBreakPending, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'overlay presentation failure resumes Spend but keeps the recovery request pending',
    (tester) async {
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        tracker.dispose();
        eyeBreakPresenter.dispose();
        controller.dispose();
        await tester.runAsync(() async {
          await Hive.close();
          await tempDirectory.delete(recursive: true);
        });
      });
      await tester.runAsync(() async {
        await _startSession(spendRepository, controller, id: 'writing');
      });
      final originalSessionId = controller.activeSpendSession!.id;
      await _mountSpendScreen(
        tester,
        controller,
        clock,
        tracker,
        eyeBreakPresenter,
        wakelockService,
      );

      await _requestBreakAndWaitForOverlay(tester, tracker, eyeBreakPresenter);
      expect(eyeBreakPresenter.returnLabel, 'Test writing');
      expect(controller.activeSpendSession!.isPaused, isTrue);

      eyeBreakPresenter.result.complete(null);
      await _waitForAsyncState(
        tester,
        () => controller.activeSpendSession?.isPaused == false,
        reason: 'Spend should resume after overlay presentation fails.',
      );

      expect(controller.activeSpendSession!.id, originalSessionId);
      expect(controller.activeSpendSession!.isPaused, isFalse);
      expect(tracker.isBreakPending, isTrue);
      expect(
        tracker.breakOrigin,
        EyeBreakRequestOrigin.interruptedSessionRecovery,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a stale Eye Break callback never resumes a replacement Spend session',
    (tester) async {
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        tracker.dispose();
        eyeBreakPresenter.dispose();
        controller.dispose();
        await tester.runAsync(() async {
          await Hive.close();
          await tempDirectory.delete(recursive: true);
        });
      });
      await tester.runAsync(() async {
        await _startSession(spendRepository, controller, id: 'first-activity');
      });
      final originalSessionId = controller.activeSpendSession!.id;
      await _mountSpendScreen(
        tester,
        controller,
        clock,
        tracker,
        eyeBreakPresenter,
        wakelockService,
      );

      await _requestBreakAndWaitForOverlay(tester, tracker, eyeBreakPresenter);
      expect(controller.activeSpendSession!.isPaused, isTrue);

      await tester.runAsync(() async {
        await controller.discardSpend();
        await _startSession(
          spendRepository,
          controller,
          id: 'replacement-activity',
        );
      });
      final replacementSessionId = controller.activeSpendSession!.id;
      expect(replacementSessionId, isNot(originalSessionId));

      eyeBreakPresenter.result.complete(true);
      await _waitForAsyncState(
        tester,
        () =>
            !tracker.isBreakPending &&
            controller.activeSpendSession?.isPaused == false,
        reason: 'The replacement Spend session should remain running.',
      );

      expect(controller.activeSpendSession!.id, replacementSessionId);
      expect(controller.activeSpendSession!.isPaused, isFalse);
      expect(tracker.isBreakPending, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _startSession(
  SpendItemRepository repository,
  FocusController controller, {
  required String id,
}) async {
  final activity = SpendItemModel(
    id: id,
    presetKey: id,
    name: 'Test ${id.replaceAll('-', ' ')}',
    lossPer10Min: 5,
    archived: false,
    order: 0,
  );
  await repository.save(activity);
  await controller.startSpend(item: activity, targetSeconds: 600);
}

Future<void> _mountSpendScreen(
  WidgetTester tester,
  FocusController controller,
  GuardedClock clock,
  ScreenTimeTracker tracker,
  _ControlledEyeBreakPresenter eyeBreakPresenter,
  WakelockService wakelockService,
) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(
    withScreenUtil(
      (_) => MultiProvider(
        providers: [
          ChangeNotifierProvider<FocusController>.value(value: controller),
          Provider<GuardedClock>.value(value: clock),
          Provider<ScreenTimeTracker>.value(value: tracker),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: SpendSessionScreen(
            wakelockService: wakelockService,
            eyeBreakPresenter: eyeBreakPresenter.present,
            onEyeBreakError: eyeBreakPresenter.reportError,
            onEyeBreakStage: eyeBreakPresenter.recordStage,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _requestBreakAndWaitForOverlay(
  WidgetTester tester,
  ScreenTimeTracker tracker,
  _ControlledEyeBreakPresenter eyeBreakPresenter,
) async {
  expect(
    tracker.isTracking,
    isTrue,
    reason: 'The mounted Spend screen should own an active tracking scope.',
  );

  // Start the callback in a real async zone. _runEyeBreak awaits a
  // SharedPreferences write while pausing Spend; running only the setup in
  // runAsync is not enough because this request starts that async chain.
  await tester.runAsync(() async {
    tracker.requestBreak();
    await Future.any<void>([
      eyeBreakPresenter.requested.future,
      eyeBreakPresenter.error.future.then<void>((error) {
        throw StateError(
          'Spend Eye Break flow failed before presentation: $error',
        );
      }),
    ]).timeout(
      const Duration(seconds: 5),
      onTimeout: () => throw TimeoutException(
        'SpendSessionScreen did not request the Eye Break presenter. '
        'Recovery session recorded=${tracker.recoverySessionId != null}. '
        'Pending=${tracker.isBreakPending}; generation=${tracker.breakGeneration}; '
        'stages=${eyeBreakPresenter.stages.join(' -> ')}.',
      ),
    );
  });
  await tester.pump();
  expect(eyeBreakPresenter.callCount, 1);
}

Future<void> _waitForAsyncState(
  WidgetTester tester,
  bool Function() condition, {
  required String reason,
}) async {
  await tester.runAsync(() async {
    final stopwatch = Stopwatch()..start();
    while (!condition()) {
      if (stopwatch.elapsed >= const Duration(seconds: 5)) {
        throw TimeoutException(reason);
      }
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
  });
  await tester.pump();
}

class _ControlledEyeBreakPresenter {
  final Completer<void> requested = Completer<void>();
  final Completer<bool?> result = Completer<bool?>();
  final Completer<Object> error = Completer<Object>();
  final List<String> stages = <String>[];
  final ValueNotifier<bool> visibility = ValueNotifier<bool>(false);
  int callCount = 0;
  String? returnLabel;
  WakelockService? receivedWakelockService;

  void recordStage(String stage) => stages.add(stage);

  void reportError(Object value, StackTrace stackTrace) {
    if (!error.isCompleted) error.complete(value);
  }

  Future<bool?> present(
    BuildContext context, {
    required String returnLabel,
    required WakelockService wakelockService,
  }) async {
    callCount++;
    this.returnLabel = returnLabel;
    receivedWakelockService = wakelockService;
    visibility.value = true;
    if (!requested.isCompleted) requested.complete();
    try {
      return await result.future;
    } finally {
      visibility.value = false;
    }
  }

  void dispose() => visibility.dispose();
}
