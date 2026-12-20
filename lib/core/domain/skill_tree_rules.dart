import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/domain/skill_curve.dart';
import 'package:life_game/core/models/skill_model.dart';

class SkillTreeNodeState {
  const SkillTreeNodeState({
    required this.rootSkillId,
    required this.depth,
    required this.rootLevel,
    required this.requiredLevel,
    required this.isValidPath,
    required this.isUnlocked,
  });

  final String rootSkillId;
  final int depth;
  final int rootLevel;
  final int requiredLevel;
  final bool isValidPath;
  final bool isUnlocked;
}


abstract final class SkillTreeRules {
  static SkillModel rootOf(
    SkillModel skill,
    SkillModel? Function(String id) findById,
  ) {
    var current = skill;
    final visited = <String>{current.id};
    while (current.parentSkillId != null) {
      final parent = findById(current.parentSkillId!);
      if (parent == null || !visited.add(parent.id)) break;
      current = parent;
    }
    return current;
  }

  static SkillTreeNodeState evaluate({
    required SkillModel node,
    required SkillModel root,
    required int rootSkillXp,
    required SkillModel? Function(String id) findById,
  }) {
    var depth = 0;
    var current = node;
    final visited = <String>{node.id};
    var isValidPath =
        root.parentSkillId == null &&
        root.kindOrNull != null &&
        node.kindOrNull == root.kindOrNull &&
        node.characteristicId == root.characteristicId;

    while (isValidPath && current.id != root.id) {
      final parentId = current.parentSkillId;
      if (parentId == null) {
        isValidPath = false;
        break;
      }
      final parent = findById(parentId);
      if (parent == null ||
          !visited.add(parent.id) ||
          parent.kindOrNull != root.kindOrNull ||
          parent.characteristicId != root.characteristicId) {
        isValidPath = false;
        break;
      }
      depth++;
      current = parent;
      if (depth > EconomyConfig.treeUnlockLevels.length) {
        isValidPath = false;
        break;
      }
    }

    isValidPath = isValidPath && current.id == root.id;
    final safeDepth = isValidPath ? depth : 0;
    final required = safeDepth == 0
        ? 1
        : EconomyConfig.treeUnlockLevels[safeDepth - 1];
    final rootLevel = SkillCurve.levelFor(rootSkillXp);
    return SkillTreeNodeState(
      rootSkillId: root.id,
      depth: safeDepth,
      rootLevel: rootLevel,
      requiredLevel: required,
      isValidPath: isValidPath,
      isUnlocked: isValidPath && (safeDepth == 0 || rootLevel >= required),
    );
  }

  static bool canOpenDepth(int rootLevel, int depth) {
    if (depth < 1 || depth > EconomyConfig.treeUnlockLevels.length) {
      return false;
    }
    return rootLevel >= EconomyConfig.treeUnlockLevels[depth - 1];
  }
}
