import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/widgets/app_text_entry_dialog.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/domain/skill_curve.dart';
import 'package:life_game/core/domain/skill_tree_rules.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/core/widgets/level_ring.dart';
import 'package:life_game/features/profession/presentation/controllers/profession_controller.dart';
import 'package:life_game/features/skills/presentation/widgets/add_skill_sheet.dart';
import 'package:life_game/features/skills/presentation/screens/skill_page.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/widgets/skill_operation_feedback.dart';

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
      title: strings.stageThreeText('profession_add_skill'),
      onSave: (name) async {
        await controller.addTreeNode(parentSkillId: parent.id, name: name);
      },
    );
  }

  Future<String?> _askName(BuildContext context, String initial) {
    final strings = AppStrings.instance;
    return AppTextEntryDialog.show(
      context,
      title: strings.stageThreeText('rename'),
      initialValue: initial,
      decoration: InputDecoration(
        labelText: strings.stageThreeText('enter_name'),
      ),
      cancelLabel: strings.stageThreeText('cancel'),
      saveLabel: strings.stageThreeText('save'),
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
        title: Text(strings.stageThreeText('confirm_delete')),
        content: Text(strings.stageThreeText('delete_skill_confirm')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(strings.stageThreeText('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(strings.stageThreeText('delete'))),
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
    final stageThreeText = strings.stageThreeText;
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
          title: Text(stageThreeText('skill_tree')),
        ),
        body: Center(
          child: Padding(
            padding: AppSizes.screenPadding,
            child: Text(
              stageThreeText('profession_empty_skills'),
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
      appBar: AppBar(title: Text(strings.presetName(root.presetKey, root.name))),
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
          _SkillTreeOverviewHero(
            skillName: strings.presetName(root.presetKey, root.name),
            level: rootLevel,
            progress: progress,
            currentLevelXp: currentLevelXp,
            xpForNextLevel: xpForNextLevel,
          ),
          AppSizes.gapH12,
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  'Skill Tree',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: context.palette.onSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
              ),
              Text(
                'Root-level unlocks',
                maxLines: 1,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: context.palette.muted,
                  fontSize: 10,
                  height: 1.2,
                ),
              ),
            ],
          ),
          AppSizes.gapH12,
          _TreeNodeCard(
            skill: root,
            depth: 0,
            onOpen: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => SkillPage(skillId: root.id),
            )),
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
            final canAddChild = state.isValidPath &&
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
                _TreeNodeCard(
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
                      ? () => _runAction(context, () => _addNode(context, skill))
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

class _SkillTreeOverviewHero extends StatelessWidget {
  const _SkillTreeOverviewHero({
    required this.skillName,
    required this.level,
    required this.progress,
    required this.currentLevelXp,
    required this.xpForNextLevel,
  });

  final String skillName;
  final int level;
  final double progress;
  final int currentLevelXp;
  final int xpForNextLevel;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final xpSummary =
        '$currentLevelXp / $xpForNextLevel Skill XP · '
        '${(progress * 100).round()}%';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.s12,
        vertical: AppSizes.s10,
      ),
      decoration: BoxDecoration(
        gradient: isDark ? AppColors.skillTreeHeroDarkGradient : null,
        color: isDark ? null : AppColors.skillTreeHeroLightBackground,
        borderRadius: BorderRadius.circular(AppSizes.scale(15)),
        border: Border.all(
          color: isDark
              ? AppColors.skillTreeHeroDarkBorder
              : AppColors.skillTreeHeroLightBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: AppSizes.scale(52),
            height: AppSizes.scale(52),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.skillTreeHeroIconBackground,
              borderRadius: BorderRadius.circular(AppSizes.scale(14)),
              border: Border.all(color: AppColors.skillTreeHeroIconBorder),
            ),
            child: AppSvgIcon(
              AppAssets.iconBookOpen,
              size: AppSizes.scale(22),
              color: AppColors.skillTreeHeroIconColor,
            ),
          ),
          AppSizes.gapW10,
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SIGNATURE SKILL',
                  maxLines: 1,
                  style: textTheme.labelSmall?.copyWith(
                    color: isDark
                        ? AppColors.skillTreeHeroEyebrow
                        : AppColors.skillTreeHeroLightEyebrow,
                    fontSize: 8,
                    letterSpacing: 1.7,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                AppSizes.gapH4,
                Text(
                  skillName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    color: isDark
                        ? AppColors.skillTreeHeroDarkTitle
                        : AppColors.skillTreeHeroLightTitle,
                    fontSize: 15,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                AppSizes.gapH4,
                Text(
                  xpSummary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                  style: textTheme.labelSmall?.copyWith(
                    color: isDark
                        ? AppColors.skillTreeHeroSubtitle
                        : AppColors.skillTreeHeroLightSubtitle,
                    fontSize: 10,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
          AppSizes.gapW8,
          _SkillTreeProgressRing(level: level, progress: progress),
        ],
      ),
    );
  }
}

class _SkillTreeProgressRing extends StatelessWidget {
  const _SkillTreeProgressRing({
    required this.level,
    required this.progress,
  });

  final int level;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: AppSizes.scale(58),
      height: AppSizes.scale(58),
      padding: EdgeInsets.all(AppSizes.scale(2)),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isDark
              ? AppColors.skillTreeRingDarkBorder
              : AppColors.skillTreeRingLightBorder,
          width: AppSizes.scale(2),
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark
                    ? AppColors.skillTreeRingDarkColor
                    : AppColors.skillTreeRingLightColor)
                .withValues(alpha: 0.07),
            blurRadius: 0,
            spreadRadius: AppSizes.scale(2),
          ),
        ],
      ),
      child: LevelRing(
        value: progress,
        size: AppSizes.scale(54),
        strokeWidth: AppSizes.scale(3.5),
        innerInset: AppSizes.scale(7),
        color: isDark
            ? AppColors.skillTreeRingDarkColor
            : AppColors.skillTreeRingLightColor,
        trackColor: isDark
            ? AppColors.skillTreeRingDarkTrack
            : AppColors.skillTreeRingLightTrack,
        innerColor: isDark
            ? AppColors.skillTreeRingDarkCenter
            : AppColors.skillTreeRingLightCenter,
        showGlow: false,
        child: Text(
          'Lv $level',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: isDark
                ? AppColors.skillTreeRingDarkText
                : AppColors.skillTreeRingLightText,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            height: 1.0,
          ),
        ),
      ),
    );
  }
}

class _TreeNodeCard extends StatelessWidget {
  const _TreeNodeCard({
    required this.skill,
    required this.depth,
    required this.onOpen,
    this.state,
    this.onAdd,
    this.onRename,
    this.onDelete,
  });

  final SkillModel skill;
  final int depth;
  final SkillTreeNodeState? state;
  final VoidCallback? onOpen;
  final VoidCallback? onAdd;
  final VoidCallback? onRename;
  final VoidCallback? onDelete;

  Future<void> _showNodeActions(
    BuildContext context,
    Offset globalPosition,
  ) async {
    if (onAdd == null && onRename == null && onDelete == null) return;
    final strings = AppStrings.instance;
    final screenSize = MediaQuery.sizeOf(context);
    final items = <PopupMenuEntry<String>>[
      if (onAdd != null)
        PopupMenuItem(
          value: 'add',
          child: Text(strings.stageThreeText('profession_add_skill')),
        ),
      if (onRename != null)
        PopupMenuItem(
          value: 'rename',
          child: Text(strings.stageThreeText('rename')),
        ),
      if (onDelete != null)
        PopupMenuItem(
          value: 'delete',
          child: Text(strings.stageThreeText('delete')),
        ),
    ];
    final action = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        globalPosition.dx,
        globalPosition.dy,
        screenSize.width - globalPosition.dx,
        screenSize.height - globalPosition.dy,
      ),
      items: items,
    );
    if (!context.mounted) return;
    switch (action) {
      case 'add':
        onAdd?.call();
        return;
      case 'rename':
        onRename?.call();
        return;
      case 'delete':
        onDelete?.call();
        return;
      default:
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final stageThreeText = AppStrings.instance.stageThreeText;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final unlocked = state?.isUnlocked ?? true;
    final required = state?.requiredLevel ?? 1;
    final title = AppStrings.instance.presetName(skill.presetKey, skill.name);
    final subtitle = depth == 0
        ? stageThreeText('skill_tree_unlock')
        : unlocked
        ? '${stageThreeText('skill_tree_depth').replaceFirst('{depth}', '$depth')} · ${stageThreeText('skill_tree_unlock')}'
        : stageThreeText('skill_tree_locked').replaceFirst('{level}', '$required');

    final nodeSurface = isDark
        ? unlocked
            ? AppColors.skillTreeNodeDarkBackground
            : AppColors.skillTreeNodeDarkLockedBackground
        : AppColors.skillTreeNodeLightBackground;
    final nodeBorder = isDark
        ? unlocked
            ? AppColors.skillTreeNodeDarkActiveBorder
            : AppColors.skillTreeNodeDarkBorder
        : AppColors.skillTreeNodeLightBorder;
    final chipBackground = unlocked
        ? (isDark
            ? AppColors.darkChipSelectedBackground
            : AppColors.lightChipSelectedBackground)
        : (isDark
            ? AppColors.darkChipBackground
            : AppColors.lightChipBackground);
    final chipBorder = unlocked
        ? (isDark
            ? AppColors.darkChipSelectedBorder
            : AppColors.lightChipSelectedBorder)
        : (isDark
            ? AppColors.darkChipBorder
            : AppColors.lightChipBorder);
    final chipForeground = unlocked
        ? (isDark
            ? AppColors.darkChipSelectedText
            : AppColors.lightChipSelectedText)
        : (isDark
            ? AppColors.darkChipText
            : AppColors.lightChipText);

    return Opacity(
      opacity: unlocked ? 1 : 0.62,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPressStart: (details) =>
            _showNodeActions(context, details.globalPosition),
        child: Material(
          color: nodeSurface,
          borderRadius: BorderRadius.circular(AppSizes.scale(12)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onOpen,
            borderRadius: BorderRadius.circular(AppSizes.scale(12)),
            child: Container(
              constraints: const BoxConstraints(
                minHeight: AppSizes.minimumInteractiveDimension,
              ),
              padding: EdgeInsets.symmetric(
                horizontal: AppSizes.scale(10),
                vertical: AppSizes.scale(8),
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSizes.scale(12)),
                border: Border.all(
                  color: nodeBorder,
                  width: AppSizes.borderWidth,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: AppSizes.scale(29),
                    height: AppSizes.scale(29),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.skillTreeNodeIconBackground,
                      borderRadius: BorderRadius.circular(AppSizes.scale(10)),
                    ),
                    child: unlocked
                        ? Icon(
                            Icons.check_rounded,
                            size: AppSizes.scale(16),
                            color: AppColors.skillTreeNodeIconColor,
                          )
                        : AppSvgIcon(
                            AppAssets.iconLock,
                            size: AppSizes.scale(15),
                            color: AppColors.skillTreeNodeIconColor,
                          ),
                  ),
                  SizedBox(width: AppSizes.scale(9)),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  color: isDark
                                      ? AppColors.skillTreeNodeDarkTitle
                                      : AppColors.skillTreeNodeLightTitle,
                                  fontSize: 11,
                                  height: 1.15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            AppSizes.gapW4,
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: AppSizes.scale(10),
                                vertical: AppSizes.scale(5),
                              ),
                              decoration: BoxDecoration(
                                color: chipBackground,
                                borderRadius: BorderRadius.circular(
                                  AppSizes.radiusPill,
                                ),
                                border: Border.all(color: chipBorder),
                              ),
                              child: Text(
                                unlocked ? 'ACTIVE' : 'LOCKED',
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: chipForeground,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.2,
                                  height: 1.0,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: isDark
                                ? AppColors.skillTreeNodeDarkSubtitle
                                : AppColors.skillTreeNodeLightSubtitle,
                            fontSize: 9,
                            height: 1.15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}