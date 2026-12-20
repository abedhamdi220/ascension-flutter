import 'package:life_game/core/constants/constants.dart';


class InventorySelectionModel {
  const InventorySelectionModel({
    required this.slot,
    required this.itemKey,
    this.isUserSelected = true,
  });

  final String slot;
  final String itemKey;


  final bool isUserSelected;

  static const int hiveTypeId = HiveTypeIds.inventorySelection;
}
