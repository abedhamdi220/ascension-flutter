import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/models/inventory_selection_model.dart';


class InventorySelectionModelAdapter
    extends TypeAdapter<InventorySelectionModel> {
  @override
  final int typeId = HiveTypeIds.inventorySelection;

  @override
  InventorySelectionModel read(BinaryReader reader) {
    final fieldCount = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < fieldCount; i++) reader.readByte(): reader.read(),
    };
    return InventorySelectionModel(
      slot: fields[0] as String,
      itemKey: fields[1] as String,
      isUserSelected: fields[2] as bool? ?? true,
    );
  }

  @override
  void write(BinaryWriter writer, InventorySelectionModel obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.slot)
      ..writeByte(1)
      ..write(obj.itemKey)
      ..writeByte(2)
      ..write(obj.isUserSelected);
  }
}
