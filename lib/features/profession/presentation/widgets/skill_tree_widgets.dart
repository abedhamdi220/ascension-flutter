import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/domain/skill_tree_rules.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/core/widgets/level_ring.dart';

class SkillTreeOverviewHero extends StatelessWidget {
  const SkillTreeOverviewHero({
    required this.skillName,
    required this.level,
    required this.progress,
    required this.currentLevelXp,
    required this.xpForNextLevel,
    super.key,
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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(1) >= 1.5;
          final emblem = Container(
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
          );
          final textContent = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SIGNATURE SKILL',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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
          );
          final progressRing = SkillTreeProgressRing(
            level: level,
            progress: progress,
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [emblem, progressRing],
                ),
                AppSizes.gapH8,
                textContent,
              ],
            );
          }

          return Row(
            children: [
              emblem,
              AppSizes.gapW10,
              Expanded(child: textContent),
              AppSizes.gapW8,
              progressRing,
            ],
          );
        },
      ),
    );
  }
}

class SkillTreeProgressRing extends StatelessWidget {
  const SkillTreeProgressRing({
    required this.level,
    required this.progress,
    super.key,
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
            color:
                (isDark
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

class SkillTreeNodeCard extends StatelessWidget {
  const SkillTreeNodeCard({
    required this.skill,
    required this.depth,
    required this.onOpen,
    this.state,
    this.onAdd,
    this.onRename,
    this.onDelete,
    super.key,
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
        PopupMenuItem(value: 'add', child: Text(strings.professionAddSkill)),
      if (onRename != null)
        PopupMenuItem(value: 'rename', child: Text(strings.commonRename)),
      if (onDelete != null)
        PopupMenuItem(value: 'delete', child: Text(strings.commonDelete)),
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
    final strings = AppStrings.instance;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final unlocked = state?.isUnlocked ?? true;
    final required = state?.requiredLevel ?? 1;
    final title = AppStrings.instance.presetName(skill.presetKey, skill.name);
    final subtitle = depth == 0
        ? strings.skillTreeUnlock
        : unlocked
        ? '${strings.skillTreeDepth.replaceFirst('{depth}', '$depth')} · ${strings.skillTreeUnlock}'
        : strings.skillTreeLocked.replaceFirst('{level}', '$required');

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
        ? (context.palette.chipSelectedBackground)
        : (context.palette.chipBackground);
    final chipBorder = unlocked
        ? (context.palette.chipSelectedBorder)
        : (context.palette.chipBorder);
    final chipForeground = unlocked
        ? (context.palette.chipSelectedText)
        : (context.palette.chipText);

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
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(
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
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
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
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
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
