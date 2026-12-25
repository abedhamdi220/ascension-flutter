import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/domain/skill_curve.dart';
import 'package:life_game/core/domain/skill_tree_rules.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_text_entry_dialog.dart';
import 'package:life_game/core/widgets/skill_operation_feedback.dart';
import 'package:life_game/features/profession/presentation/controllers/profession_controller.dart';
import 'package:life_game/features/profession/presentation/widgets/skill_tree_widgets.dart';
import 'package:life_game/features/skills/presentation/screens/skill_page.dart';
import 'package:life_game/features/skills/presentation/widgets/add_skill_sheet.dart';

class SkillTreeScreen extends StatelessWidget {
  const SkillTreeScreen({required this.rootSkillId, super.key});

  final String rootSkillId;

  Future<void> _runAction(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (error) {
      if (!context.mounted) return;
      SkillOperationFeedback.show(context, error);
    }
  }

  Future<void> _addNode(BuildContext context, SkillModel parent) async {
    final controller = context.read<ProfessionController>();
    final strings = AppStrings.instance;
    await AddSkillSheet.show(
      context,
      title: strings.professionAddSkill,
      onSave: (name) async {
        await controller.addTreeNode(parentSkillId: parent.id, name: name);
      },
    );
  }

  Future<String?> _askName(BuildContext context, String initial) {
    final strings = AppStrings.instance;
    return AppTextEntryDialog.show(
      context,
      title: strings.commonRename,
      initialValue: initial,
      decoration: InputDecoration(labelText: strings.commonEnterName),
      cancelLabel: strings.commonCancel,
      saveLabel: strings.commonSave,
    );
  }

  Future<void> _renameNode(BuildContext context, SkillModel skill) async {
    final name = await _askName(context, skill.name);
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    await context.read<ProfessionController>().renameSkill(skill.id, name);
  }

  Future<void> _deleteNode(BuildContext context, SkillModel skill) async {
    final strings = AppStrings.instance;
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.commonConfirmDelete),
        content: Text(strings.skillDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(strings.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(strings.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<ProfessionController>().deleteSkill(skill.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final controller = context.watch<ProfessionController>();
    final root = controller.skillById(rootSkillId);

    if (root == null ||
        root.kindKey != 'profession' ||
        root.parentSkillId != null ||
        root.characteristicId == null ||
        !controller.characteristics.any(
          (characteristic) => characteristic.id == root.characteristicId,
        )) {
      return Scaffold(
        backgroundColor: context.palette.background,
        appBar: AppBar(
          backgroundColor: context.palette.background,
          surfaceTintColor: Colors.transparent,
          title: Text(strings.skillTreeTitle),
        ),
        body: Center(
          child: Padding(
            padding: AppSizes.screenPadding,
            child: Text(
              strings.professionEmptySkills,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final rootXp = controller.skillXp(root.id);
    final rootLevel = SkillCurve.levelFor(rootXp);
    final progress = SkillCurve.progressFor(rootXp);
    final currentLevelXp = SkillCurve.currentLevelXp(rootXp);
    final xpForNextLevel = SkillCurve.xpRequiredForNextLevel(rootXp);
    final nodes = <_TreeNode>[];
    final visitedSkillIds = <String>{root.id};

    void visit(SkillModel parent, int depth) {
      // The product rules allow a maximum depth of three. The visited set also
      // prevents corrupt cyclic legacy links from causing infinite recursion.
      if (depth > 3) return;
      for (final child in controller.childrenOf(parent.id)) {
        if (!visitedSkillIds.add(child.id)) continue;
        nodes.add(_TreeNode(skill: child, depth: depth));
        visit(child, depth + 1);
      }
    }

    visit(root, 1);

    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(
          strings.presetName(root.presetKey, root.name),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: ColoredBox(
        color: context.palette.background,
        child: SafeArea(
          top: false,
          child: AppContentWidth(
            child: ListView(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSizes.s16,
                AppSizes.s8,
                AppSizes.s16,
                AppSizes.s24,
              ),
              children: [
                SkillTreeOverviewHero(
                  skillName: strings.presetName(root.presetKey, root.name),
                  level: rootLevel,
                  progress: progress,
                  currentLevelXp: currentLevelXp,
                  xpForNextLevel: xpForNextLevel,
                ),
                AppSizes.gapH12,
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSizes.s8,
                  runSpacing: AppSizes.s4,
                  children: [
                    Text(
                      'Skill Tree',
                      maxLines: 1,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: context.palette.onSurface,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    Text(
                      'Root-level unlocks',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.palette.muted,
                        fontSize: 10,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
                AppSizes.gapH12,
                SkillTreeNodeCard(
                  skill: root,
                  depth: 0,
                  onOpen: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SkillPage(skillId: root.id),
                    ),
                  ),
                  onAdd: SkillTreeRules.canOpenDepth(rootLevel, 1)
                      ? () => _runAction(context, () => _addNode(context, root))
                      : null,
                ),
                ...nodes.map((node) {
                  final skill = node.skill;
                  final state = SkillTreeRules.evaluate(
                    node: skill,
                    root: root,
                    rootSkillXp: rootXp,
                    findById: controller.skillById,
                  );
                  final nextDepth = node.depth + 1;
                  final canAddChild =
                      state.isValidPath &&
                      SkillTreeRules.canOpenDepth(rootLevel, nextDepth);

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: AppSizes.scale(5)),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Padding(
                          padding: EdgeInsetsDirectional.only(
                            start: AppSizes.scale(23),
                          ),
                          child: Container(
                            width: AppSizes.scale(2),
                            height: AppSizes.scale(10),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  AppColors.skillTreeConnectorStart,
                                  AppColors.skillTreeConnectorEnd,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: AppSizes.scale(5)),
                      SkillTreeNodeCard(
                        skill: skill,
                        depth: node.depth,
                        state: state,
                        onOpen: state.isUnlocked
                            ? () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => SkillPage(skillId: skill.id),
                                ),
                              )
                            : null,
                        onAdd: canAddChild
                            ? () => _runAction(
                                context,
                                () => _addNode(context, skill),
                              )
                            : null,
                        onRename: () => _runAction(
                          context,
                          () => _renameNode(context, skill),
                        ),
                        onDelete: () => _runAction(
                          context,
                          () => _deleteNode(context, skill),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TreeNode {
  const _TreeNode({required this.skill, required this.depth});

  final SkillModel skill;
  final int depth;
}
