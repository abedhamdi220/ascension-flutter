import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/models/profession_model.dart';

class ProfessionRepository {
  ProfessionRepository(this._box);

  final Box<ProfessionModel> _box;

  ProfessionModel? getCurrent() => _box.get(Constants.singletonKey);

  Future<void> save(ProfessionModel profession) =>
      _box.put(Constants.singletonKey, profession);

  Future<void> clear() => _box.delete(Constants.singletonKey);

  Stream<void> watchChanges() => _box.watch().map<void>((_) {});
}
