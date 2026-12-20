import 'package:life_game/core/domain/inventory_catalog.dart';

class CharacterUnlockItem {
  const CharacterUnlockItem({required this.key, required this.labelKey});

  final String key;
  final String labelKey;
}

abstract final class CharacterUnlockCatalog {
  static const Map<String, String> _labelKeys = {
    'platinum': 'unlockAppearancePlatinum',
    'rising_knight': 'unlockTitleRisingKnight',
    'ebony': 'unlockAppearanceEbony',
    'strategist': 'unlockTitleStrategist',
    'royal': 'unlockAppearanceRoyal',
    'fortress': 'unlockTitleFortress',
    'sovereign': 'unlockTitleSovereign',
    'grandmaster': 'unlockTitleGrandmaster',
  };

  static List<CharacterUnlockItem> unlockedBetween(int before, int after) {
    if (after <= before) return const [];
    return List.unmodifiable(
      InventoryCatalog.all
          .where(
            (item) =>
                item.kind != InventoryItemKind.badge &&
                item.unlockLevel > before &&
                item.unlockLevel <= after,
          )
          .map(
            (item) => CharacterUnlockItem(
              key: item.key,
              labelKey: _labelKeys[item.key] ?? item.key,
            ),
          ),
    );
  }
}
