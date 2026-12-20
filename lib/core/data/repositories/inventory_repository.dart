import 'package:hive_ce/hive.dart';
import 'package:life_game/core/models/inventory_selection_model.dart';

class InventoryRepository {
  InventoryRepository(this._box);

  final Box<InventorySelectionModel> _box;

  InventorySelectionModel? selectionFor(String slot) => _box.get(slot);

  List<InventorySelectionModel> getAll() => List.unmodifiable(_box.values);

  Future<void> saveSelection({
    required String slot,
    required String itemKey,
    bool isUserSelected = true,
  }) async {
    if (slot != 'skin' && slot != 'title') {
      throw ArgumentError.value(slot, 'slot', 'must be skin or title');
    }
    if (itemKey.trim().isEmpty) {
      throw ArgumentError.value(itemKey, 'itemKey', 'must not be empty');
    }
    await _box.put(
      slot,
      InventorySelectionModel(
        slot: slot,
        itemKey: itemKey,
        isUserSelected: isUserSelected,
      ),
    );
  }

  Stream<void> watchChanges() => _box.watch().map<void>((_) {});
}
