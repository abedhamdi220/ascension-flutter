enum InventoryItemKind { skin, title, badge }

class InventoryCatalogItem {
  const InventoryCatalogItem({
    required this.key,
    required this.name,
    required this.kind,
    this.unlockLevel = 1,
    this.achievementKey,
    this.artworkReady = true,
  });

  final String key;
  final String name;
  final InventoryItemKind kind;
  final int unlockLevel;
  final String? achievementKey;
  final bool artworkReady;
}

abstract final class InventoryCatalog {
  static const String defaultSkinKey = 'classic_gold';

  static const List<InventoryCatalogItem> skins = [
    InventoryCatalogItem(
      key: 'classic_gold',
      name: 'Classic Gold',
      kind: InventoryItemKind.skin,
    ),
    InventoryCatalogItem(
      key: 'platinum',
      name: 'Platinum',
      kind: InventoryItemKind.skin,
      unlockLevel: 11,
      artworkReady: false,
    ),
    InventoryCatalogItem(
      key: 'ebony',
      name: 'Ebony',
      kind: InventoryItemKind.skin,
      unlockLevel: 21,
      artworkReady: false,
    ),
    InventoryCatalogItem(
      key: 'royal',
      name: 'Royal',
      kind: InventoryItemKind.skin,
      unlockLevel: 31,
      artworkReady: false,
    ),
  ];

  static const List<InventoryCatalogItem> titles = [
    InventoryCatalogItem(
      key: 'apprentice',
      name: 'Apprentice',
      kind: InventoryItemKind.title,
    ),
    InventoryCatalogItem(
      key: 'rising_knight',
      name: 'Rising Knight',
      kind: InventoryItemKind.title,
      unlockLevel: 11,
    ),
    InventoryCatalogItem(
      key: 'strategist',
      name: 'Strategist',
      kind: InventoryItemKind.title,
      unlockLevel: 21,
    ),
    InventoryCatalogItem(
      key: 'fortress',
      name: 'Fortress',
      kind: InventoryItemKind.title,
      unlockLevel: 31,
    ),
    InventoryCatalogItem(
      key: 'sovereign',
      name: 'Sovereign',
      kind: InventoryItemKind.title,
      unlockLevel: 41,
    ),
    InventoryCatalogItem(
      key: 'grandmaster',
      name: 'Grandmaster',
      kind: InventoryItemKind.title,
      unlockLevel: 51,
    ),
  ];

  static const List<InventoryCatalogItem> badges = [
    InventoryCatalogItem(
      key: 'badge_first_step',
      name: 'First Step',
      kind: InventoryItemKind.badge,
      achievementKey: 'first_step',
    ),
    InventoryCatalogItem(
      key: 'badge_focus_master',
      name: 'Focus Master',
      kind: InventoryItemKind.badge,
      achievementKey: 'focus_master',
    ),
    InventoryCatalogItem(
      key: 'badge_skill_builder',
      name: 'Skill Builder',
      kind: InventoryItemKind.badge,
      achievementKey: 'skill_builder',
    ),
    InventoryCatalogItem(
      key: 'badge_entrepreneur',
      name: 'Entrepreneur',
      kind: InventoryItemKind.badge,
      achievementKey: 'entrepreneur',
    ),
    InventoryCatalogItem(
      key: 'badge_consistency',
      name: 'Consistency',
      kind: InventoryItemKind.badge,
      achievementKey: 'consistency',
    ),
    InventoryCatalogItem(
      key: 'badge_goal_master',
      name: 'Goal Master',
      kind: InventoryItemKind.badge,
      achievementKey: 'goal_master',
    ),
  ];

  static List<InventoryCatalogItem> get all => [...skins, ...titles, ...badges];

  static const int totalCount = 16;
}
