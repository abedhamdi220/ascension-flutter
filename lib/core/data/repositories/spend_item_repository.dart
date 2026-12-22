import 'package:hive_ce/hive.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/spend_item_model.dart';

class SpendItemRepository {
  SpendItemRepository(this._box);

  final Box<SpendItemModel> _box;

  List<SpendItemModel> getAll() {
    final items = _box.values.toList();
    items.sort((a, b) => a.order.compareTo(b.order));
    return items;
  }

  List<SpendItemModel> getActive() =>
      getAll().where((item) => !item.archived).toList(growable: false);

  SpendItemModel? getById(String id) => _box.get(id);

  Future<void> save(SpendItemModel item) => _box.put(item.id, item);

  Stream<void> watchChanges() => _box.watch().map((_) {});

  Future<void> seedDefaults(IdGenerator ids) async {
    const defaults = <({String key, String name, int loss})>[
      (key: 'instagram', name: 'Instagram', loss: 12),
      (key: 'facebook', name: 'Facebook', loss: 12),
      (key: 'tiktok', name: 'TikTok', loss: 15),
      (key: 'youtube', name: 'YouTube', loss: 10),
      (key: 'gaming', name: 'Gaming', loss: 10),
    ];

    final existingKeys = getAll()
        .map((item) => item.presetKey)
        .whereType<String>()
        .toSet();
    var nextOrder = getAll().fold<int>(0, (maxOrder, item) {
      return item.order >= maxOrder ? item.order + 1 : maxOrder;
    });

    for (final item in defaults) {
      if (existingKeys.contains(item.key)) continue;
      await save(
        SpendItemModel(
          id: ids.next(),
          presetKey: item.key,
          name: item.name,
          lossPer10Min: item.loss,
          archived: false,
          order: nextOrder++,
        ),
      );
    }
  }
}
