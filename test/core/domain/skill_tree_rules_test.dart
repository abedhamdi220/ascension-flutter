import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/domain/skill_tree_rules.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/models/skill_model.dart';

void main() {
  SkillModel skill({
    required String id,
    String? parentId,
    String characteristicId = 'characteristic-1',
    SkillKindEnum kind = SkillKindEnum.profession,
  }) => SkillModel.fromKind(
    id: id,
    kind: kind,
    name: id,
    order: 0,
    remainderSeconds: 0,
    customActivities: const [],
    createdAt: 1,
    characteristicId: characteristicId,
    parentSkillId: parentId,
  );

  test('evaluates all three unlock depths against the root level', () {
    final root = skill(id: 'root');
    final first = skill(id: 'first', parentId: root.id);
    final second = skill(id: 'second', parentId: first.id);
    final third = skill(id: 'third', parentId: second.id);
    final all = {
      for (final item in [root, first, second, third]) item.id: item,
    };

    final firstLocked = SkillTreeRules.evaluate(
      node: first,
      root: root,
      rootSkillXp: _xpForLevel(4),
      findById: (id) => all[id],
    );
    expect(firstLocked.depth, 1);
    expect(firstLocked.requiredLevel, 5);
    expect(firstLocked.isValidPath, isTrue);
    expect(firstLocked.isUnlocked, isFalse);

    final firstUnlocked = SkillTreeRules.evaluate(
      node: first,
      root: root,
      rootSkillXp: _xpForLevel(5),
      findById: (id) => all[id],
    );
    expect(firstUnlocked.isUnlocked, isTrue);

    final secondUnlocked = SkillTreeRules.evaluate(
      node: second,
      root: root,
      rootSkillXp: _xpForLevel(10),
      findById: (id) => all[id],
    );
    expect(secondUnlocked.depth, 2);
    expect(secondUnlocked.requiredLevel, 10);
    expect(secondUnlocked.isUnlocked, isTrue);

    final thirdUnlocked = SkillTreeRules.evaluate(
      node: third,
      root: root,
      rootSkillXp: _xpForLevel(20),
      findById: (id) => all[id],
    );
    expect(thirdUnlocked.depth, 3);
    expect(thirdUnlocked.requiredLevel, 20);
    expect(thirdUnlocked.isUnlocked, isTrue);
  });

  test('keeps an orphaned node locked even when XP is high', () {
    final root = skill(id: 'root');
    final orphan = skill(id: 'orphan');
    final state = SkillTreeRules.evaluate(
      node: orphan,
      root: root,
      rootSkillXp: _xpForLevel(60),
      findById: (_) => null,
    );

    expect(state.isValidPath, isFalse);
    expect(state.isUnlocked, isFalse);
  });

  test('keeps a node from another characteristic locked', () {
    final root = skill(id: 'root');
    final foreignRoot = skill(id: 'foreign-root', characteristicId: 'other');
    final foreignChild = skill(
      id: 'foreign-child',
      parentId: foreignRoot.id,
      characteristicId: 'other',
    );
    final state = SkillTreeRules.evaluate(
      node: foreignChild,
      root: root,
      rootSkillXp: _xpForLevel(60),
      findById: (id) => id == foreignRoot.id ? foreignRoot : null,
    );

    expect(state.isValidPath, isFalse);
    expect(state.isUnlocked, isFalse);
  });

  test('keeps cyclic links locked without recursing forever', () {
    final root = skill(id: 'root');
    final first = skill(id: 'first', parentId: 'second');
    final second = skill(id: 'second', parentId: 'first');
    final state = SkillTreeRules.evaluate(
      node: first,
      root: root,
      rootSkillXp: _xpForLevel(60),
      findById: (id) => switch (id) {
        'first' => first,
        'second' => second,
        _ => null,
      },
    );

    expect(state.isValidPath, isFalse);
    expect(state.isUnlocked, isFalse);
  });
}

int _xpForLevel(int level) => level * (level - 1) * 50;
