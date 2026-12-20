import 'package:hive_ce/hive.dart';
import 'package:life_game/core/models/characteristic_model.dart';

class CharacteristicRepository {
  CharacteristicRepository(this._box);

  final Box<CharacteristicModel> _box;

  List<CharacteristicModel> getByProfession(String professionId) {
    final result = _box.values
        .where((item) => item.professionId == professionId)
        .toList();
    result.sort((a, b) => a.order.compareTo(b.order));
    return result;
  }

  CharacteristicModel? getById(String id) => _box.get(id);

  Future<void> save(CharacteristicModel characteristic) =>
      _box.put(characteristic.id, characteristic);

  Future<void> delete(String id) => _box.delete(id);

  Stream<void> watchChanges() => _box.watch().map<void>((_) {});
}
