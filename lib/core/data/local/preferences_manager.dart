import 'dart:async';

import 'dart:convert';

import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/domain/day_tier_rules.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PreferencesManager {
  PreferencesManager(this._prefs);

  final SharedPreferences _prefs;
  Map<String, int>? _activityBonusXpCache;
  ValueNotifier<DailyTierRequirements>? _dailyTierRequirementsNotifier;
  Future<void> _activityBonusMutationTail = Future<void>.value();
  Future<void> _activeSessionMutationTail = Future<void>.value();
  Future<void> _activeSpendSessionMutationTail = Future<void>.value();
  Future<void> _activeChessSessionMutationTail = Future<void>.value();
  Future<void> _brainGameCompletionMutationTail = Future<void>.value();

  static Future<PreferencesManager> create() async {
    return PreferencesManager(await SharedPreferences.getInstance());
  }

  T? _read<T>(String key) {
    final value = _prefs.get(key);
    return value is T ? value : null;
  }

  // ── Appearance ─────────────────────────────────────────────────
  bool get isDarkMode => _read<bool>(PrefKeys.isDarkMode) ?? true;

  Future<void> setDarkMode(bool value) async {
    final saved = await _prefs.setBool(PrefKeys.isDarkMode, value);
    if (!saved) throw StateError('Could not persist theme preference.');
  }

  // ── Onboarding ─────────────────────────────────────────────────
  bool get onboardingComplete =>
      _read<bool>(PrefKeys.onboardingComplete) ?? false;

  Future<void> setOnboardingComplete(bool value) async {
    final saved = await _prefs.setBool(PrefKeys.onboardingComplete, value);
    if (!saved) throw StateError('Could not persist onboarding state.');
  }

  // ── Daily report (Decision 42) ─────────────────────────────────
  String? get lastReportDay {
    final value = _read<String>(PrefKeys.lastReportDay);
    if (value == null) return null;
    try {
      DayKey.parse(value);
      return value;
    } on FormatException {
      return null;
    }
  }

  Future<void> setLastReportDay(String dayKey) async {
    DayKey.parse(dayKey);
    final saved = await _prefs.setString(PrefKeys.lastReportDay, dayKey);
    if (!saved) throw StateError('Could not persist report day.');
  }

  // ── Active session (JSON) ──────────────────────────────────────
  String? get activeSession => _read<String>(PrefKeys.activeSession);

  Future<T> _serializeActiveSessionMutation<T>(Future<T> Function() operation) {
    final completer = Completer<T>();
    _activeSessionMutationTail = _activeSessionMutationTail.then((_) async {
      try {
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<void> setActiveSession(String json) {
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Active session must be a JSON object.');
    }
    return _serializeActiveSessionMutation(() async {
      final saved = await _prefs.setString(PrefKeys.activeSession, json);
      if (!saved) throw StateError('Could not persist active session.');
    });
  }

  Future<void> clearActiveSession() =>
      _serializeActiveSessionMutation(() async {
        final removed = await _prefs.remove(PrefKeys.activeSession);
        if (!removed) throw StateError('Could not clear active session.');
      });

  // ── Active Spend session ───────────────────────────────────────
  String? get activeSpendSession => _read<String>(PrefKeys.activeSpendSession);

  Future<T> _serializeActiveSpendSessionMutation<T>(
    Future<T> Function() operation,
  ) {
    final completer = Completer<T>();
    _activeSpendSessionMutationTail = _activeSpendSessionMutationTail.then((
      _,
    ) async {
      try {
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<void> setActiveSpendSession(String json) {
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'Active Spend session must be a JSON object.',
      );
    }
    return _serializeActiveSpendSessionMutation(() async {
      final saved = await _prefs.setString(PrefKeys.activeSpendSession, json);
      if (!saved) throw StateError('Could not persist active Spend session.');
    });
  }

  Future<void> clearActiveSpendSession() =>
      _serializeActiveSpendSessionMutation(() async {
        final removed = await _prefs.remove(PrefKeys.activeSpendSession);
        if (!removed) throw StateError('Could not clear active Spend session.');
      });

  // ── Active chess session (JSON) ────────────────────────────────
  String? get activeChessSession => _read<String>(PrefKeys.activeChessSession);

  Future<T> _serializeActiveChessSessionMutation<T>(
    Future<T> Function() operation,
  ) {
    final completer = Completer<T>();
    _activeChessSessionMutationTail = _activeChessSessionMutationTail.then((
      _,
    ) async {
      try {
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<void> setActiveChessSession(String json) {
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'Active chess session must be a JSON object.',
      );
    }
    return _serializeActiveChessSessionMutation(() async {
      final saved = await _prefs.setString(PrefKeys.activeChessSession, json);
      if (!saved) throw StateError('Could not persist active chess session.');
    });
  }

  Future<void> clearActiveChessSession() =>
      _serializeActiveChessSessionMutation(() async {
        final removed = await _prefs.remove(PrefKeys.activeChessSession);
        if (!removed) throw StateError('Could not clear active chess session.');
      });

  // ── Chess completion receipt (JSON) ────────────────────────────
  String? get chessCompletionReceipt =>
      _read<String>(PrefKeys.chessCompletionReceipt);

  Future<void> setChessCompletionReceipt(String json) {
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'Chess completion receipt must be a JSON object.',
      );
    }
    return _serializeActiveChessSessionMutation(() async {
      final saved = await _prefs.setString(
        PrefKeys.chessCompletionReceipt,
        json,
      );
      if (!saved) {
        throw StateError('Could not persist chess completion receipt.');
      }
    });
  }

  Future<void> clearChessCompletionReceipt() =>
      _serializeActiveChessSessionMutation(() async {
        final removed = await _prefs.remove(PrefKeys.chessCompletionReceipt);
        if (!removed) {
          throw StateError('Could not clear chess completion receipt.');
        }
      });

  // ── Brain-game completion receipt (Schulte / Stroop) ───────────
  String? get brainGameCompletionReceipt =>
      _read<String>(PrefKeys.brainGameCompletionReceipt);

  Future<T> _serializeBrainGameCompletionMutation<T>(
    Future<T> Function() operation,
  ) {
    final completer = Completer<T>();
    _brainGameCompletionMutationTail = _brainGameCompletionMutationTail.then((
      _,
    ) async {
      try {
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<void> setBrainGameCompletionReceipt(String json) {
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'Brain-game completion receipt must be a JSON object.',
      );
    }
    return _serializeBrainGameCompletionMutation(() async {
      final saved = await _prefs.setString(
        PrefKeys.brainGameCompletionReceipt,
        json,
      );
      if (!saved) {
        throw StateError('Could not persist brain-game completion receipt.');
      }
    });
  }

  Future<void> clearBrainGameCompletionReceipt() =>
      _serializeBrainGameCompletionMutation(() async {
        final removed = await _prefs.remove(
          PrefKeys.brainGameCompletionReceipt,
        );
        if (!removed) {
          throw StateError('Could not clear brain-game completion receipt.');
        }
      });

  // ── Accumulated brain-game time (Stroop / Schulte) ─────────────
  int get brainGameAccumulatedSeconds {
    final value = _read<int>(PrefKeys.brainGameAccumulatedSeconds);
    return value != null && value >= 0 ? value : 0;
  }

  Future<void> setBrainGameAccumulatedSeconds(int seconds) async {
    if (seconds < 0) throw ArgumentError.value(seconds, 'seconds');
    await _writeInt(PrefKeys.brainGameAccumulatedSeconds, seconds);
  }

  // ── Accumulated chess time (play / training) ───────────────────
  int get chessAccumulatedSeconds {
    final value = _read<int>(PrefKeys.chessAccumulatedSeconds);
    return value != null && value >= 0 ? value : 0;
  }

  Future<void> setChessAccumulatedSeconds(int seconds) async {
    if (seconds < 0) throw ArgumentError.value(seconds, 'seconds');
    await _writeInt(PrefKeys.chessAccumulatedSeconds, seconds);
  }

  // ── Last day when daily attention decay was applied (6 a.m.) ──
  String? get lastDailyDecayDay {
    final value = _read<String>(PrefKeys.lastDailyDecayDay);
    if (value == null) return null;
    try {
      DayKey.parse(value);
      return value;
    } on FormatException {
      return null;
    }
  }

  Future<void> setLastDailyDecayDay(String dayKey) async {
    DayKey.parse(dayKey);
    final saved = await _prefs.setString(PrefKeys.lastDailyDecayDay, dayKey);
    if (!saved) throw StateError('Could not persist daily decay day.');
  }

  // ── Schulte: best time in milliseconds ─────────────────────────
  int? get schulteBestMs {
    final value = _read<int>(PrefKeys.schulteBestMs);
    return value != null && value > 0 ? value : null;
  }

  Future<void> setSchulteBestMs(int value) async {
    if (value <= 0) throw ArgumentError.value(value, 'value');
    final saved = await _prefs.setInt(PrefKeys.schulteBestMs, value);
    if (!saved) throw StateError('Could not persist Schulte record.');
  }

  // ── Eye-rest reminders ──────────────────────────────────────────
  // Default true preserves the existing behavior for installations that
  // predate the explicit enable/disable preference.
  bool get eyeBreakEnabled => _read<bool>(PrefKeys.eyeBreakEnabled) ?? true;

  Future<void> setEyeBreakEnabled(bool enabled) async {
    final saved = await _prefs.setBool(PrefKeys.eyeBreakEnabled, enabled);
    if (!saved) throw StateError('Could not persist eye-break preference.');
  }

  // ── Session notification preferences ───────────────────────────
  // Default true preserves the existing notification behavior for users
  // upgrading from versions without per-feature notification controls.
  bool get spendSessionNotificationsEnabled =>
      _read<bool>(PrefKeys.spendSessionNotificationsEnabled) ?? true;

  Future<void> setSpendSessionNotificationsEnabled(bool enabled) async {
    final saved = await _prefs.setBool(
      PrefKeys.spendSessionNotificationsEnabled,
      enabled,
    );
    if (!saved) {
      throw StateError('Could not persist Spend notification preference.');
    }
  }

  bool get chessSessionNotificationsEnabled =>
      _read<bool>(PrefKeys.chessSessionNotificationsEnabled) ?? true;

  Future<void> setChessSessionNotificationsEnabled(bool enabled) async {
    final saved = await _prefs.setBool(
      PrefKeys.chessSessionNotificationsEnabled,
      enabled,
    );
    if (!saved) {
      throw StateError('Could not persist Chess notification preference.');
    }
  }

  bool get skillSessionNotificationsEnabled =>
      _read<bool>(PrefKeys.skillSessionNotificationsEnabled) ?? true;

  Future<void> setSkillSessionNotificationsEnabled(bool enabled) async {
    final saved = await _prefs.setBool(
      PrefKeys.skillSessionNotificationsEnabled,
      enabled,
    );
    if (!saved) {
      throw StateError('Could not persist Skill notification preference.');
    }
  }

  // ── Eye-break interval: 15, 20, or 30 minutes (Decision 15) ──
  int get eyeBreakEveryMinutes {
    final value = _read<int>(PrefKeys.eyeBreakEveryMinutes);
    return EconomyConfig.eyeBreakEveryMinutesOptions.contains(value)
        ? value!
        : EconomyConfig.eyeBreakEveryMinutesDefault;
  }

  Future<void> setEyeBreakEveryMinutes(int minutes) {
    if (!EconomyConfig.eyeBreakEveryMinutesOptions.contains(minutes)) {
      throw ArgumentError.value(
        minutes,
        'minutes',
        'must be one of ${EconomyConfig.eyeBreakEveryMinutesOptions}',
      );
    }
    return _writeInt(PrefKeys.eyeBreakEveryMinutes, minutes);
  }

  // ── Daily rank requirements ─────────────────────────────────────
  int get epicMinSalesCents {
    final value = _read<int>(PrefKeys.epicMinSalesCents);
    if (value == null || value < 0 || value > EconomyConfig.maxMoneyCents) {
      return EconomyConfig.dayTierEpicMinSalesCentsDefault;
    }
    return value;
  }

  int get legendaryMinHeartSkillXp {
    final value = _read<int>(PrefKeys.legendaryMinHeartSkillXp);
    if (value == null || value < 0) {
      return EconomyConfig.dayTierLegendaryMinHeartSkillXpDefault;
    }
    return value;
  }

  DailyTierRequirements get dailyTierRequirements => DailyTierRequirements(
    epicMinSalesCents: epicMinSalesCents,
    legendaryMinHeartSkillXp: legendaryMinHeartSkillXp,
  );

  ValueListenable<DailyTierRequirements> get dailyTierRequirementsListenable =>
      _dailyTierRequirementsNotifier ??= ValueNotifier<DailyTierRequirements>(
        dailyTierRequirements,
      );

  Future<void> setEpicMinSalesCents(int cents) async {
    if (cents < 0 || cents > EconomyConfig.maxMoneyCents) {
      throw ArgumentError.value(
        cents,
        'cents',
        'must be between 0 and ${EconomyConfig.maxMoneyCents}',
      );
    }
    await _writeInt(PrefKeys.epicMinSalesCents, cents);
    _notifyDailyTierRequirementsChanged();
  }

  Future<void> setLegendaryMinHeartSkillXp(int xp) async {
    if (xp < 0) {
      throw ArgumentError.value(xp, 'xp', 'must be non-negative');
    }
    await _writeInt(PrefKeys.legendaryMinHeartSkillXp, xp);
    _notifyDailyTierRequirementsChanged();
  }

  void _notifyDailyTierRequirementsChanged() {
    final notifier = _dailyTierRequirementsNotifier;
    if (notifier == null) return;
    notifier.value = dailyTierRequirements;
  }

  // ── Skill activity XP bonuses (Decision 7) ─────────────────────

  Map<String, int> get activityBonusXpMap {
    final cached = _activityBonusXpCache;
    if (cached != null) return cached;

    final raw = _read<String>(PrefKeys.activityBonusXp);
    if (raw == null || raw.isEmpty) {
      return _activityBonusXpCache = const <String, int>{};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return _activityBonusXpCache = const <String, int>{};
      }
      final result = <String, int>{};
      for (final entry in decoded.entries) {
        final value = entry.value;
        if (value is int &&
            value >= EconomyConfig.activityBonusMin &&
            value <= EconomyConfig.activityBonusMax) {
          result[entry.key] = value;
        }
      }
      return _activityBonusXpCache = Map.unmodifiable(result);
    } on FormatException {
      return _activityBonusXpCache = const <String, int>{};
    }
  }

  Future<void> setActivityBonusXp(String activityKey, int bonusXp) {
    final cleanKey = activityKey.trim();
    if (cleanKey.isEmpty ||
        bonusXp < EconomyConfig.activityBonusMin ||
        bonusXp > EconomyConfig.activityBonusMax) {
      return Future<void>.error(ArgumentError('Invalid activity bonus'));
    }

    final completer = Completer<void>();
    _activityBonusMutationTail = _activityBonusMutationTail.then((_) async {
      try {
        final updated = Map<String, int>.of(activityBonusXpMap)
          ..[cleanKey] = bonusXp;
        final saved = await _prefs.setString(
          PrefKeys.activityBonusXp,
          jsonEncode(updated),
        );
        if (!saved) throw StateError('Could not persist activity bonus.');
        _activityBonusXpCache = Map.unmodifiable(updated);
        completer.complete();
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  // ── Schema version (migration plan, Phase 9) ───────────────────
  int get schemaVersion {
    final value = _prefs.get(PrefKeys.schemaVersion);
    if (value == null) return 0;
    if (value is! int || value < 0) {
      throw StateError('Stored schema version is invalid.');
    }
    return value;
  }

  Future<void> setSchemaVersion(int value) async {
    if (value < 0 || value > Constants.schemaVersion) {
      throw ArgumentError.value(value, 'value', 'unsupported schema version');
    }
    await _writeInt(PrefKeys.schemaVersion, value);
  }

  Future<void> _writeInt(String key, int value) async {
    final saved = await _prefs.setInt(key, value);
    if (!saved) throw StateError('Could not persist preference: $key.');
  }
}
