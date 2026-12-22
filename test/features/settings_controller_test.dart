import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/local/daily_rank_snapshot_hive_adapter.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/data/repositories/daily_rank_snapshot_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/data/repositories/spend_item_repository.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/daily_rank_snapshot_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/models/spend_item_model.dart';
import 'package:life_game/core/services/eye_break_notification_service.dart';
import 'package:life_game/core/services/screen_time_tracker.dart';
import 'package:life_game/features/settings/presentation/controllers/settings_controller.dart';

class _FakeEyeBreakNotificationService extends EyeBreakNotificationService {
  bool enabled = true;
  bool automaticDue = false;
  bool recoveryDue = false;
  int setEnabledCalls = 0;

  @override
  Future<void> setEnabled(bool value) async {
    setEnabledCalls++;
    enabled = value;
    if (!value) automaticDue = false;
    // An interrupted-session recovery marker is deliberately preserved.
  }

  @override
  Future<bool> markBreakDue() async {
    automaticDue = true;
    return true;
  }

  @override
  Future<bool> markRecoveryBreakDue({String? sessionId, String? kind}) async {
    recoveryDue = true;
    return true;
  }

  @override
  Future<bool> hasAutomaticBreakDue() async => automaticDue;

  @override
  Future<bool> hasRecoveryBreakDue() async => recoveryDue;

  @override
  Future<bool> ackAutomaticBreakDue() async {
    automaticDue = false;
    return true;
  }

  @override
  Future<void> ackBreakDue() async {
    automaticDue = false;
    recoveryDue = false;
  }

  @override
  Future<void> cancelAlarmOnly() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDirectory;
  late PreferencesManager preferences;
  late SpendItemRepository spendRepository;
  late SkillRepository skillRepository;
  late DailyRankSnapshotRepository snapshotRepository;
  late GuardedClock clock;
  late SettingsController controller;
  late ScreenTimeTracker screenTimeTracker;
  late _FakeEyeBreakNotificationService eyeBreakNotifications;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-settings-',
    );
    Hive.init(tempDirectory.path);
    SharedPreferences.setMockInitialValues({});

    if (!Hive.isAdapterRegistered(HiveTypeIds.spendItem)) {
      Hive.registerAdapter(SpendItemModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.skill)) {
      Hive.registerAdapter(SkillModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.dailyRankSnapshot)) {
      Hive.registerAdapter(DailyRankSnapshotModelAdapter());
    }

    spendRepository = SpendItemRepository(
      await Hive.openBox<SpendItemModel>(BoxNames.spendItem),
    );
    skillRepository = SkillRepository(
      await Hive.openBox<SkillModel>(BoxNames.skill),
    );
    snapshotRepository = DailyRankSnapshotRepository(
      await Hive.openBox<DailyRankSnapshotModel>(BoxNames.dailyRankSnapshot),
    );
    preferences = await PreferencesManager.create();
    eyeBreakNotifications = _FakeEyeBreakNotificationService();
    screenTimeTracker = ScreenTimeTracker(
      preferences: preferences,
      notificationService: eyeBreakNotifications,
    );
    clock = GuardedClock(ManualClock(DateTime(2026, 12, 20, 10)));

    controller = SettingsController(
      preferences: preferences,
      spendRepository: spendRepository,
      skillRepository: skillRepository,
      idGenerator: IdGenerator(clock: clock),
      dailyRankSnapshotRepository: snapshotRepository,
      clock: clock,
      notificationService: eyeBreakNotifications,
      screenTimeTracker: screenTimeTracker,
    );
  });

  tearDown(() async {
    controller.dispose();
    screenTimeTracker.dispose();
    await Future<void>.delayed(Duration.zero);
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  test('exposes default rank requirements', () {
    expect(controller.epicMinSalesAmount, 5);
    expect(controller.epicMinSalesCents, 500);
    expect(controller.legendaryMinHeartSkillXp, 4);
  });

  test('updates rank requirements and syncs today snapshot', () async {
    await controller.updateEpicMinSalesAmount(12);
    await controller.updateLegendaryMinHeartSkillXp(7);

    expect(controller.epicMinSalesAmount, 12);
    expect(controller.epicMinSalesCents, 1200);
    expect(controller.legendaryMinHeartSkillXp, 7);
    expect(preferences.epicMinSalesCents, 1200);
    expect(preferences.legendaryMinHeartSkillXp, 7);

    final snapshot = snapshotRepository.getByDay('2026-12-20');
    expect(snapshot, isNotNull);
    expect(snapshot!.epicMinSalesCents, 1200);
    expect(snapshot.legendaryMinHeartSkillXp, 7);
  });

  test('disabling Eye Break clears optional reminders through the injected tracker', () async {
    screenTimeTracker.requestBreak();
    expect(screenTimeTracker.isBreakPending, isTrue);
    expect(
      screenTimeTracker.breakOrigin,
      EyeBreakRequestOrigin.automaticReminder,
    );

    await controller.updateEyeBreakEnabled(false);

    expect(controller.eyeBreakEnabled, isFalse);
    expect(preferences.eyeBreakEnabled, isFalse);
    expect(eyeBreakNotifications.enabled, isFalse);
    expect(eyeBreakNotifications.setEnabledCalls, 1);
    expect(eyeBreakNotifications.automaticDue, isFalse);
    expect(screenTimeTracker.isBreakPending, isFalse);
  });

  test(
    'disabling Eye Break preserves an interrupted-session recovery obligation',
    () async {
      await controller.updateEyeBreakEnabled(false);
      screenTimeTracker.requestBreak(
        origin: EyeBreakRequestOrigin.interruptedSessionRecovery,
      );
      expect(screenTimeTracker.isBreakPending, isTrue);

      await controller.updateEyeBreakEnabled(false);

      expect(controller.eyeBreakEnabled, isFalse);
      expect(eyeBreakNotifications.enabled, isFalse);
      expect(eyeBreakNotifications.recoveryDue, isTrue);
      expect(screenTimeTracker.isBreakPending, isTrue);
      expect(
        screenTimeTracker.breakOrigin,
        EyeBreakRequestOrigin.interruptedSessionRecovery,
      );
    },
  );

  test('rejects negative rank requirements', () async {
    await expectLater(
      () => controller.updateEpicMinSalesAmount(-1),
      throwsArgumentError,
    );
    await expectLater(
      () => controller.updateLegendaryMinHeartSkillXp(-1),
      throwsArgumentError,
    );
  });
}
