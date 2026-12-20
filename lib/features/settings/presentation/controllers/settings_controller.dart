import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/mixins/safe_notify_mixin.dart';
import 'package:life_game/core/models/spend_item_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/data/repositories/spend_item_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';

class SettingsController extends ChangeNotifier with SafeNotifyMixin {
  SettingsController({
    required PreferencesManager preferences,
    required SpendItemRepository spendRepository,
    required SkillRepository skillRepository,
    required this._idGenerator,
  }) : _preferences = preferences,
       _spendRepository = spendRepository,
       _skillRepository = skillRepository,
       _eyeBreakEveryMinutes = preferences.eyeBreakEveryMinutes,
       _eyeBreakEnabled = preferences.eyeBreakEnabled,
       _activities = spendRepository.getActive(),
       _skills = skillRepository.getAll(),
       _activityBonuses = preferences.activityBonusXpMap {
    _skillsSubscription = _skillRepository.watchChanges().listen((_) {
      _skills = _skillRepository.getAll();
      notifyListeners();
    });
  }

  final PreferencesManager _preferences;
  final SpendItemRepository _spendRepository;
  final SkillRepository _skillRepository;
  final IdGenerator _idGenerator;
  late final StreamSubscription<void> _skillsSubscription;

  int _eyeBreakEveryMinutes;
  bool _eyeBreakEnabled;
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
  List<SpendItemModel> get activities => List.unmodifiable(_activities);
  List<SkillModel> get skills => _skills;

  int activityBonusXpFor(String activityKey) =>
      _activityBonuses[activityKey] ?? EconomyConfig.activityBonusDefault;

  Future<void> updateEyeBreakEnabled(bool enabled) => _serialize(() async {
    await _preferences.setEyeBreakEnabled(enabled);
    _eyeBreakEnabled = enabled;
    notifyListeners();
  });

  Future<void> updateEyeBreakEveryMinutes(int minutes) => _serialize(() async {
    if (!EconomyConfig.eyeBreakEveryMinutesOptions.contains(minutes)) {
      throw ArgumentError.value(minutes, 'minutes');
    }
    await _preferences.setEyeBreakEveryMinutes(minutes);
    _eyeBreakEveryMinutes = minutes;
    notifyListeners();
  });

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
    super.dispose();
  }
}
