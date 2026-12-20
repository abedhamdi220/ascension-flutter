import 'package:life_game/core/domain/skill_curve.dart';
import 'package:life_game/core/models/skill_model.dart';

abstract final class CharacteristicRules {
  static int levelFor(
    Iterable<SkillModel> skills,
    int Function(String id) xpFor,
  ) {
    final items = skills.toList(growable: false);
    if (items.isEmpty) return 1;
    final total = items.fold<int>(
      0,
      (sum, skill) => sum + SkillCurve.levelFor(xpFor(skill.id)),
    );
    return (total / items.length).floor();
  }

  static double progressFor(
    Iterable<SkillModel> skills,
    int Function(String id) xpFor,
  ) {
    final items = skills.toList(growable: false);
    if (items.isEmpty) return 0;
    final total = items.fold<double>(
      0,
      (sum, skill) => sum + SkillCurve.progressFor(xpFor(skill.id)),
    );
    return total / items.length;
  }

  static int levelForGroups(
    Iterable<Iterable<SkillModel>> groups,
    int Function(String id) xpFor,
  ) {
    final items = groups.toList(growable: false);
    if (items.isEmpty) return 1;
    final total = items.fold<int>(
      0,
      (sum, group) => sum + levelFor(group, xpFor),
    );
    return (total / items.length).floor();
  }

  static double progressForGroups(
    Iterable<Iterable<SkillModel>> groups,
    int Function(String id) xpFor,
  ) {
    final items = groups.toList(growable: false);
    if (items.isEmpty) return 0;
    final total = items.fold<double>(
      0,
      (sum, group) => sum + progressFor(group, xpFor),
    );
    return total / items.length;
  }
}
