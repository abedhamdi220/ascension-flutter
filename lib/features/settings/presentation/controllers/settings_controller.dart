import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/data/repositories/daily_rank_snapshot_repository.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/daily_rank_snapshot_model.dart';
import 'package:life_game/core/mixins/safe_notify_mixin.dart';
import 'package:life_game/core/models/spend_item_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/data/repositories/spend_item_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/services/eye_break_notification_service.dart';
import 'package:life_game/core/services/screen_time_tracker.dart';
import 'package:life_game/core/services/session_notification_service.dart';

class SettingsController extends ChangeNotifier with SafeNotifyMixin {
  SettingsController({
    required PreferencesManager preferences,
    required SpendItemRepository spendRepository,
    required SkillRepository skillRepository,
    required this._idGenerator,
    this._dailyRankSnapshotRepository,
    this._clock,
    this._notificationService,
    this._screenTimeTracker,
    this._sessionNotificationService,
  }) : _preferences = preferences,
       _spendRepository = spendRepository,
       _skillRepository = skillRepository,
       _eyeBreakEveryMinutes = preferences.eyeBreakEveryMinutes,
       _eyeBreakEnabled = preferences.eyeBreakEnabled,
       _spendNotificationsEnabled =
           preferences.spendSessionNotificationsEnabled,
       _chessNotificationsEnabled =
           preferences.chessSessionNotificationsEnabled,
       _skillNotificationsEnabled =
           preferences.skillSessionNotificationsEnabled,
       _epicMinSalesCents = preferences.epicMinSalesCents,
       _legendaryMinHeartSkillXp = preferences.legendaryMinHeartSkillXp,
       _activities = spendRepository.getActive(),
       _skills = skillRepository.getAll(),
       _activityBonuses = preferences.activityBonusXpMap {
    _skillsSubscription = _skillRepository.watchChanges().listen((_) {
      if (isDisposed) return;
      _skills = _skillRepository.getAll();
      notifyListeners();
    });
    _activitiesSubscription = _spendRepository.watchChanges().listen((_) {
      if (isDisposed) return;
      _reloadActivities();
    });
  }

  final PreferencesManager _preferences;
  final SpendItemRepository _spendRepository;
  final SkillRepository _skillRepository;
  final IdGenerator _idGenerator;
  final DailyRankSnapshotRepository? _dailyRankSnapshotRepository;
  final GuardedClock? _clock;
  final EyeBreakNotificationService? _notificationService;
  final ScreenTimeTracker? _screenTimeTracker;
  final SessionNotificationService? _sessionNotificationService;
  late final StreamSubscription<void> _skillsSubscription;
  late final StreamSubscription<void> _activitiesSubscription;

  int _eyeBreakEveryMinutes;
  bool _eyeBreakEnabled;
  bool _spendNotificationsEnabled;
  bool _chessNotificationsEnabled;
  bool _skillNotificationsEnabled;
  int _epicMinSalesCents;
  int _legendaryMinHeartSkillXp;
  List<SpendItemModel> _activities;
  List<SkillModel> _skills;
  Map<String, int> _activityBonuses;
  Future<void> _mutationTail = Future<void>.value();

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final completer = Completer<T>();
    _mutationTail = _mutationTail.then((_) async {
      try {
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  int get eyeBreakEveryMinutes => _eyeBreakEveryMinutes;
  bool get eyeBreakEnabled => _eyeBreakEnabled;
  bool get spendNotificationsEnabled => _spendNotificationsEnabled;
  bool get chessNotificationsEnabled => _chessNotificationsEnabled;
  bool get skillNotificationsEnabled => _skillNotificationsEnabled;
  int get epicMinSalesCents => _epicMinSalesCents;
  int get epicMinSalesAmount => _epicMinSalesCents ~/ 100;
  int get legendaryMinHeartSkillXp => _legendaryMinHeartSkillXp;
  List<SpendItemModel> get activities => List.unmodifiable(_activities);
  List<SkillModel> get skills => _skills;

  int activityBonusXpFor(String activityKey) =>
      _activityBonuses[activityKey] ?? EconomyConfig.activityBonusDefault;

  Future<bool> updateEyeBreakEnabled(bool enabled) => _serialize(() async {
    await _preferences.setEyeBreakEnabled(enabled);
    _eyeBreakEnabled = enabled;
    var permissionGranted = true;
    final notifications = _notificationService;
    if (notifications != null) {
      await notifications.setEnabled(enabled);
      if (enabled) {
        permissionGranted = await notifications.requestPermission();
      }
    }
    _screenTimeTracker?.onEyeBreakEnabledChanged(enabled);
    notifyListeners();
    return permissionGranted;
  });

  Future<void> updateSpendNotificationsEnabled(bool enabled) =>
      _updateSessionNotifications(
        feature: SessionNotificationFeature.spend,
        enabled: enabled,
        persist: _preferences.setSpendSessionNotificationsEnabled,
        updateState: () => _spendNotificationsEnabled = enabled,
      );

  Future<void> updateChessNotificationsEnabled(bool enabled) =>
      _updateSessionNotifications(
        feature: SessionNotificationFeature.chess,
        enabled: enabled,
        persist: _preferences.setChessSessionNotificationsEnabled,
        updateState: () => _chessNotificationsEnabled = enabled,
      );

  Future<void> updateSkillNotificationsEnabled(bool enabled) =>
      _updateSessionNotifications(
        feature: SessionNotificationFeature.skill,
        enabled: enabled,
        persist: _preferences.setSkillSessionNotificationsEnabled,
        updateState: () => _skillNotificationsEnabled = enabled,
      );

  Future<void> _updateSessionNotifications({
    required SessionNotificationFeature feature,
    required bool enabled,
    required Future<void> Function(bool) persist,
    required void Function() updateState,
  }) => _serialize(() async {
    await persist(enabled);
    updateState();
    // Notification permission is shared by all Android notification features.
    // Ask for it before native restore, even when Eye Break itself is disabled.
    final sessionNotifications = _sessionNotificationService;
    final permissionRequester = _notificationService;
    if (enabled &&
        sessionNotifications != null &&
        permissionRequester != null &&
        !await sessionNotifications.areNotificationsEnabled()) {
      await permissionRequester.requestPermission();
    }

    final nativeSynced = await sessionNotifications?.setFeatureEnabled(
      feature: feature,
      enabled: enabled,
    );
    if (nativeSynced == false) {
      debugPrint(
        'Session notification preference saved locally; native sync will retry on app reconciliation.',
      );
    }
    notifyListeners();
  });

  Future<void> updateEyeBreakEveryMinutes(int minutes) => _serialize(() async {
    if (!EconomyConfig.eyeBreakEveryMinutesOptions.contains(minutes)) {
      throw ArgumentError.value(minutes, 'minutes');
    }
    await _preferences.setEyeBreakEveryMinutes(minutes);
    _eyeBreakEveryMinutes = minutes;
    _screenTimeTracker?.onEyeBreakIntervalChanged();
    notifyListeners();
  });

  Future<void> updateEpicMinSalesAmount(int amount) => _serialize(() async {
    final maxAmount = EconomyConfig.maxMoneyCents ~/ 100;
    if (amount < 0 || amount > maxAmount) {
      throw ArgumentError.value(amount, 'amount');
    }
    final cents = amount * 100;
    await _preferences.setEpicMinSalesCents(cents);
    _epicMinSalesCents = cents;
    await _syncTodayRankSnapshot();
    notifyListeners();
  });

  Future<void> updateLegendaryMinHeartSkillXp(int xp) => _serialize(() async {
    if (xp < 0) {
      throw ArgumentError.value(xp, 'xp');
    }
    await _preferences.setLegendaryMinHeartSkillXp(xp);
    _legendaryMinHeartSkillXp = xp;
    await _syncTodayRankSnapshot();
    notifyListeners();
  });

  Future<void> _syncTodayRankSnapshot() async {
    final repo = _dailyRankSnapshotRepository;
    final clock = _clock;
    if (repo == null || clock == null) return;
    final now = clock.now();
    await repo.save(
      DailyRankSnapshotModel(
        dayKey: DayKey.of(now),
        epicMinSalesCents: _epicMinSalesCents,
        legendaryMinHeartSkillXp: _legendaryMinHeartSkillXp,
        recordedAt: now.millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> saveActivity({
    String? id,
    required String name,
    required int lossPer10Min,
  }) => _serialize(() async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) throw ArgumentError('Activity name is required');
    if (lossPer10Min < EconomyConfig.spendLossMin ||
        lossPer10Min > EconomyConfig.spendLossMax) {
      throw ArgumentError.value(lossPer10Min, 'lossPer10Min');
    }
    SpendItemModel? current;
    if (id != null) {
      for (final item in _spendRepository.getAll()) {
        if (item.id == id) {
          current = item;
          break;
        }
      }
      if (current == null) {
        throw StateError('The activity being edited no longer exists.');
      }
    }
    final item = SpendItemModel(
      id: current?.id ?? _idGenerator.next(),
      // Keep the stable seed identity even if the user renames a preset.
      // Otherwise seedDefaults would recreate the old default at next launch.
      presetKey: current?.presetKey,
      name: cleanName,
      lossPer10Min: lossPer10Min,
      archived: false,
      order: current?.order ?? _spendRepository.getAll().length,
    );
    await _spendRepository.save(item);
    _reloadActivities();
  });

  Future<void> setActivityBonusXp(String activityKey, int bonusXp) =>
      _serialize(() async {
        if (activityKey.trim().isEmpty ||
            bonusXp < EconomyConfig.activityBonusMin ||
            bonusXp > EconomyConfig.activityBonusMax) {
          throw ArgumentError.value(bonusXp, 'bonusXp');
        }
        await _preferences.setActivityBonusXp(activityKey, bonusXp);
        _activityBonuses = _preferences.activityBonusXpMap;
        notifyListeners();
      });

  Future<void> archiveActivity(String id) => _serialize(() async {
    SpendItemModel? item;
    for (final entry in _spendRepository.getAll()) {
      if (entry.id == id) {
        item = entry;
        break;
      }
    }
    if (item == null) return;
    await _spendRepository.save(item.copyWith(archived: true));
    _reloadActivities();
  });

  void _reloadActivities() {
    _activities = _spendRepository.getActive();
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_skillsSubscription.cancel());
    unawaited(_activitiesSubscription.cancel());
    super.dispose();
  }
}
