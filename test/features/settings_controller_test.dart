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
import 'package:life_game/core/services/session_notification_service.dart';
import 'package:life_game/features/settings/presentation/controllers/settings_controller.dart';

class _FakeSessionNotificationService extends SessionNotificationService {
  final List<Map<String, Object>> calls = [];
  bool notificationsEnabled = true;

  @override
  Future<bool> areNotificationsEnabled() async => notificationsEnabled;

  @override
  Future<bool> setFeatureEnabled({
    required SessionNotificationFeature feature,
    required bool enabled,
    bool restore = true,
  }) async {
    calls.add({'feature': feature, 'enabled': enabled, 'restore': restore});
    return true;
  }
}

class _FakeEyeBreakNotificationService extends EyeBreakNotificationService {
  bool enabled = true;
  bool automaticDue = false;
  bool recoveryDue = false;
  int setEnabledCalls = 0;
  int requestPermissionCalls = 0;
  bool permissionGranted = true;

  @override
  Future<bool> requestPermission() async {
    requestPermissionCalls++;
    return permissionGranted;
  }

  @override
  Future<bool> setEnabled(bool value) async {
    setEnabledCalls++;
    enabled = value;
    if (!value) automaticDue = false;
    // An interrupted-session recovery marker is deliberately preserved.
    return true;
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
  Future<bool> ackBreakDue() async {
    automaticDue = false;
    recoveryDue = false;
    return true;
  }

  @override
  Future<bool> cancelAlarmOnly() async => true;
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
  late _FakeSessionNotificationService sessionNotifications;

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
    sessionNotifications = _FakeSessionNotificationService();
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
      sessionNotificationService: sessionNotifications,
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

  test(
    'session notification preferences update independently and sync natively',
    () async {
      await controller.updateSpendNotificationsEnabled(false);
      await controller.updateSkillNotificationsEnabled(false);

      expect(eyeBreakNotifications.requestPermissionCalls, 0);
      expect(controller.spendNotificationsEnabled, isFalse);
      expect(controller.chessNotificationsEnabled, isTrue);
      expect(controller.skillNotificationsEnabled, isFalse);
      expect(preferences.spendSessionNotificationsEnabled, isFalse);
      expect(preferences.chessSessionNotificationsEnabled, isTrue);
      expect(preferences.skillSessionNotificationsEnabled, isFalse);
      expect(sessionNotifications.calls, [
        {
          'feature': SessionNotificationFeature.spend,
          'enabled': false,
          'restore': true,
        },
        {
          'feature': SessionNotificationFeature.skill,
          'enabled': false,
          'restore': true,
        },
      ]);
    },
  );

  test('requests app notification permission when enabling session alerts without Eye Break', () async {
    await controller.updateEyeBreakEnabled(false);
    await controller.updateSpendNotificationsEnabled(false);
    sessionNotifications.notificationsEnabled = false;

    await controller.updateSpendNotificationsEnabled(true);

    expect(controller.eyeBreakEnabled, isFalse);
    expect(controller.spendNotificationsEnabled, isTrue);
    expect(eyeBreakNotifications.requestPermissionCalls, 1);
    expect(sessionNotifications.calls.last, {
      'feature': SessionNotificationFeature.spend,
      'enabled': true,
      'restore': true,
    });
  });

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

  test(
    'refreshes Spend activities when another repository owner changes them',
    () async {
      const externalActivity = SpendItemModel(
        id: 'external-spend-activity',
        name: 'External Activity',
        lossPer10Min: 13,
        archived: false,
        order: 50,
      );

      await spendRepository.save(externalActivity);
      await pumpEventQueue();
      expect(
        controller.activities.map((item) => item.id),
        contains('external-spend-activity'),
      );

      await spendRepository.save(externalActivity.copyWith(archived: true));
      await pumpEventQueue();
      expect(
        controller.activities.map((item) => item.id),
        isNot(contains('external-spend-activity')),
      );
    },
  );
}
