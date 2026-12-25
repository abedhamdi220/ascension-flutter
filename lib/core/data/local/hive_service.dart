import 'dart:developer' as developer;

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/models/points_entry_model.dart';
import 'package:life_game/core/models/attention_record_model.dart';
import 'package:life_game/core/models/profile_model.dart';
import 'package:life_game/core/models/profession_model.dart';
import 'package:life_game/core/models/characteristic_model.dart';
import 'package:life_game/core/models/session_model.dart';
import 'package:life_game/core/models/progress_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/models/spend_item_model.dart';
import 'package:life_game/core/models/project_model.dart';
import 'package:life_game/core/models/project_txn_model.dart';
import 'package:life_game/core/models/goal_model.dart';
import 'package:life_game/core/models/task_model.dart';
import 'package:life_game/core/models/achievement_model.dart';
import 'package:life_game/core/models/inventory_selection_model.dart';
import 'package:life_game/core/models/daily_rank_snapshot_model.dart';
import 'package:life_game/core/data/local/daily_rank_snapshot_hive_adapter.dart';
import 'package:life_game/core/data/local/inventory_hive_adapter.dart';
import 'package:life_game/core/data/local/plan_hive_adapters.dart';
import 'package:life_game/core/data/local/business_hive_adapters.dart';

/// The only place where Hive is initialized, adapters are registered, and boxes are opened.
/// Add future models here while preserving the typeId defined in the plan.
class HiveService {
  const HiveService._();

  static bool _ready = false;
  static bool _hiveInitialized = false;
  static Future<void>? _initFuture;

  static bool get isReady => _ready;

  static Future<void> init({String? testPath}) async {
    if (_ready) return;
    final pending = _initFuture;
    if (pending != null) {
      await pending;
      return;
    }

    final future = _initialize(testPath: testPath);
    _initFuture = future;
    try {
      await future;
    } finally {
      if (identical(_initFuture, future)) _initFuture = null;
    }
  }

  static Future<void> _initialize({String? testPath}) async {
    if (!_hiveInitialized) {
      if (testPath != null) {
        Hive.init(testPath);
      } else {
        await Hive.initFlutter();
      }
      _hiveInitialized = true;
    }

    _registerAdapters();
    final openedByAttempt = <String>{};
    try {
      await _openBoxes(openedByAttempt);
      _ready = true;
    } catch (error, stackTrace) {
      for (final name in openedByAttempt.toList().reversed) {
        if (Hive.isBoxOpen(name)) {
          try {
            await Hive.box(name).close();
          } catch (closeError, closeStackTrace) {
            developer.log(
              'Failed to close Hive box $name during initialization rollback.',
              name: 'HiveService',
              error: closeError,
              stackTrace: closeStackTrace,
            );
          }
        }
      }
      _ready = false;
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  static void _registerAdapters() {
    if (!Hive.isAdapterRegistered(HiveTypeIds.profile)) {
      Hive.registerAdapter(ProfileModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.progress)) {
      Hive.registerAdapter(ProgressModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.pointsEntry)) {
      Hive.registerAdapter(PointsEntryModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.attentionRecord)) {
      Hive.registerAdapter(AttentionRecordModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.profession)) {
      Hive.registerAdapter(ProfessionModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.characteristic)) {
      Hive.registerAdapter(CharacteristicModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.session)) {
      Hive.registerAdapter(SessionModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.skill)) {
      Hive.registerAdapter(SkillModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.spendItem)) {
      Hive.registerAdapter(SpendItemModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.project)) {
      Hive.registerAdapter(ProjectModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.projectTxn)) {
      Hive.registerAdapter(ProjectTxnModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.goal)) {
      Hive.registerAdapter(GoalModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.task)) {
      Hive.registerAdapter(TaskModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.achievement)) {
      Hive.registerAdapter(AchievementModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.inventorySelection)) {
      Hive.registerAdapter(InventorySelectionModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.dailyRankSnapshot)) {
      Hive.registerAdapter(DailyRankSnapshotModelAdapter());
    }
  }

  static Future<void> _openBoxes(Set<String> openedByAttempt) async {
    await _open<ProfileModel>(BoxNames.profile, openedByAttempt);
    await _open<ProgressModel>(BoxNames.progress, openedByAttempt);
    await _open<PointsEntryModel>(BoxNames.ledger, openedByAttempt);
    await _open<AttentionRecordModel>(BoxNames.attentionLog, openedByAttempt);
    await _open<ProfessionModel>(BoxNames.profession, openedByAttempt);
    await _open<CharacteristicModel>(BoxNames.characteristic, openedByAttempt);
    await _open<SessionModel>(BoxNames.session, openedByAttempt);
    await _open<SkillModel>(BoxNames.skill, openedByAttempt);
    await _open<SpendItemModel>(BoxNames.spendItem, openedByAttempt);
    await _open<ProjectModel>(BoxNames.project, openedByAttempt);
    await _open<ProjectTxnModel>(BoxNames.projectTxn, openedByAttempt);
    await _open<GoalModel>(BoxNames.goal, openedByAttempt);
    await _open<TaskModel>(BoxNames.task, openedByAttempt);
    await _open<AchievementModel>(BoxNames.achievement, openedByAttempt);
    await _open<InventorySelectionModel>(BoxNames.inventory, openedByAttempt);
    await _open<DailyRankSnapshotModel>(
      BoxNames.dailyRankSnapshot,
      openedByAttempt,
    );
  }

  static Future<Box<T>> _open<T>(
    String name,
    Set<String> openedByAttempt,
  ) async {
    if (Hive.isBoxOpen(name)) return Hive.box<T>(name);
    openedByAttempt.add(name);

    final timelineTask = kReleaseMode ? null : developer.TimelineTask();
    timelineTask?.start('LifeGame.Hive.openBox', arguments: {'box': name});
    try {
      return await Hive.openBox<T>(name);
    } finally {
      timelineTask?.finish();
    }
  }

  static Box<T> box<T>(String name) => Hive.box<T>(name);

  static Future<void> close() async {
    try {
      await Hive.close();
    } finally {
      _ready = false;
      _hiveInitialized = false;
      _initFuture = null;
    }
  }
}
