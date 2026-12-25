import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/domain/achievement_catalog.dart';
import 'package:life_game/core/domain/inventory_catalog.dart';

void main() {
  test('achievement catalog has unique non-empty identifiers and content', () {
    expect(AchievementCatalog.all, hasLength(AchievementCatalog.count));
    expect(
      AchievementCatalog.all.map((item) => item.key).toSet(),
      hasLength(AchievementCatalog.all.length),
    );

    for (final achievement in AchievementCatalog.all) {
      expect(achievement.key.trim(), isNotEmpty);
      expect(achievement.name.trim(), isNotEmpty);
      expect(achievement.description.trim(), isNotEmpty);
      expect(achievement.medalAsset.trim(), isNotEmpty);
    }
  });

  test('inventory catalog total matches the combined item collections', () {
    expect(InventoryCatalog.all, hasLength(InventoryCatalog.totalCount));
    expect(
      InventoryCatalog.all.map((item) => item.key).toSet(),
      hasLength(InventoryCatalog.totalCount),
    );

    expect(
      InventoryCatalog.skins.every(
        (item) => item.kind == InventoryItemKind.skin,
      ),
      isTrue,
    );
    expect(
      InventoryCatalog.titles.every(
        (item) => item.kind == InventoryItemKind.title,
      ),
      isTrue,
    );
    expect(
      InventoryCatalog.badges.every(
        (item) => item.kind == InventoryItemKind.badge,
      ),
      isTrue,
    );
  });

  test('default skin exists and all badges reference real achievements', () {
    expect(
      InventoryCatalog.skins.any(
        (item) => item.key == InventoryCatalog.defaultSkinKey,
      ),
      isTrue,
    );

    final achievementKeys = AchievementCatalog.all
        .map((item) => item.key)
        .toSet();
    for (final badge in InventoryCatalog.badges) {
      expect(badge.achievementKey, isNotNull);
      expect(achievementKeys, contains(badge.achievementKey));
    }
  });

  test('unlock levels are valid and level-gated rewards are ordered', () {
    for (final item in [
      ...InventoryCatalog.skins,
      ...InventoryCatalog.titles,
    ]) {
      expect(item.unlockLevel, greaterThanOrEqualTo(1), reason: item.key);
    }

    for (final collection in [
      InventoryCatalog.skins,
      InventoryCatalog.titles,
    ]) {
      final levels = collection.map((item) => item.unlockLevel).toList();
      expect(levels, orderedEquals([...levels]..sort()));
    }
  });
}
