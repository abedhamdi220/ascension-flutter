import 'package:flutter/foundation.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/domain/age_calculator.dart';
import 'package:life_game/core/mixins/safe_notify_mixin.dart';
import 'package:life_game/core/models/profile_model.dart';
import 'package:life_game/core/data/repositories/profile_repository.dart';

class ProfileController extends ChangeNotifier with SafeNotifyMixin {
  ProfileController({
    required ProfileRepository repository,
    required this._clock,
  }) : _repository = repository,
       _profile = repository.getCurrent();

  final ProfileRepository _repository;
  final GuardedClock _clock;

  ProfileModel? _profile;
  bool _isSaving = false;

  ProfileModel? get profile => _profile;
  bool get isSaving => _isSaving;

  Future<void> saveProfile({
    required String name,
    required DateTime birthDate,
  }) async {
    if (_isSaving) throw StateError('A profile save is already in progress.');
    final cleanName = name.trim();
    if (cleanName.isEmpty) throw ArgumentError('Name is required');
    // Do not rely on DatePicker alone; another path may provide an invalid date.
    AgeCalculator.ageOn(birthDate, _clock.now());

    _isSaving = true;
    notifyListeners();
    try {
      final existing = _profile;
      final now = _clock.stamp().toUtc().millisecondsSinceEpoch;
      final next = ProfileModel(
        name: cleanName,
        birthDay: AgeCalculator.toDayKey(birthDate),
        createdAt: existing?.createdAt ?? now,
      );
      await _repository.save(next);
      _profile = next;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
