import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/models/profile_model.dart';


class ProfileRepository {
  ProfileRepository(this._box);

  final Box<ProfileModel> _box;

  ProfileModel? getCurrent() => _box.get(Constants.singletonKey);

  Future<void> save(ProfileModel profile) =>
      _box.put(Constants.singletonKey, profile);
}
