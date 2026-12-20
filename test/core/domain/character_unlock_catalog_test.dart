import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/domain/character_unlock_catalog.dart';

void main() {
  test('level-up unlocks are derived from the inventory catalog', () {
    expect(
      CharacterUnlockCatalog.unlockedBetween(10, 11).map((item) => item.key),
      ['platinum', 'rising_knight'],
    );
    expect(
      CharacterUnlockCatalog.unlockedBetween(20, 21).map((item) => item.key),
      ['ebony', 'strategist'],
    );
    expect(
      CharacterUnlockCatalog.unlockedBetween(30, 31).map((item) => item.key),
      ['royal', 'fortress'],
    );
    expect(
      CharacterUnlockCatalog.unlockedBetween(40, 41).map((item) => item.key),
      ['sovereign'],
    );
    expect(
      CharacterUnlockCatalog.unlockedBetween(50, 51).map((item) => item.key),
      ['grandmaster'],
    );
  });

  test('does not announce already-unlocked items or achievement badges', () {
    expect(CharacterUnlockCatalog.unlockedBetween(11, 11), isEmpty);
    expect(CharacterUnlockCatalog.unlockedBetween(60, 60), isEmpty);
  });
}
