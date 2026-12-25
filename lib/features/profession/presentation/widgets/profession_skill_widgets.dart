import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/domain/skill_curve.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/widgets/app_progress_bar.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/features/profession/presentation/controllers/profession_controller.dart';
import 'package:life_game/features/profession/presentation/theme/profession_screen_colors.dart';
import 'package:life_game/features/skills/presentation/screens/skill_page.dart';

String professionSkillIconAsset(String name) {
  final normalized = name.toLowerCase();
  if (normalized.contains('story') ||
      normalized.contains('narrat') ||
      normalized.contains('language') ||
      normalized.contains('writing')) {
    return AppAssets.iconBookOpen;
  }
  if (normalized.contains('design') ||
      normalized.contains('typography') ||
      normalized.contains('layout') ||
      normalized.contains('drawing')) {
    return AppAssets.iconProfessionPen;
  }
  if (normalized.contains('data') ||
      normalized.contains('system') ||
      normalized.contains('program') ||
      normalized.contains('api') ||
      normalized.contains('debug')) {
    return AppAssets.iconProfessionCode;
  }
  if (normalized.contains('heart') ||
      normalized.contains('cardio') ||
      normalized.contains('health') ||
      normalized.contains('medical')) {
    return AppAssets.iconHeart;
  }
  if (normalized.contains('muscle') ||
      normalized.contains('strength') ||
      normalized.contains('weight') ||
      normalized.contains('training')) {
    return AppAssets.foundationDumbbell;
  }
  if (normalized.contains('flex') ||
      normalized.contains('yoga') ||
      normalized.contains('mobility')) {
    return AppAssets.iconWind;
  }
  if (normalized.contains('business') ||
      normalized.contains('sales') ||
      normalized.contains('finance') ||
      normalized.contains('leadership')) {
    return AppAssets.iconChart;
  }
  if (normalized.contains('guide') ||
      normalized.contains('history') ||
      normalized.contains('culture') ||
      normalized.contains('travel')) {
    return AppAssets.iconProfessionCompass;
  }
  if (normalized.contains('project') ||
      normalized.contains('management') ||
      normalized.contains('planning')) {
    return AppAssets.iconCalendar;
  }
  return AppAssets.iconSparkle;
}

class ProfessionSkillTile extends StatelessWidget {
  const ProfessionSkillTile({
    required this.skill,
    required this.onRename,
    required this.onDelete,
    required this.onOpenTree,
    super.key,
  });

  final SkillModel skill;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  final VoidCallback onOpenTree;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final controller = context.watch<ProfessionController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tileBackground = isDark
        ? AppColors.professionSkillDarkBackground
        : AppColors.professionSkillLightBackground;
    final tileBorder = isDark
        ? AppColors.professionSkillDarkBorder
        : AppColors.professionSkillLightBorder;
    final titleColor = isDark
        ? AppColors.professionSkillDarkTitle
        : AppColors.professionSkillLightTitle;
    final metaColor = isDark
        ? AppColors.professionSkillDarkMeta
        : AppColors.professionSkillLightMeta;
    final valueColor = isDark
        ? AppColors.professionSkillDarkValue
        : AppColors.professionSkillLightValue;
    final glyphBackground = isDark
        ? AppColors.professionSkillDarkIconBackground
        : AppColors.professionSkillLightIconBackground;
    final glyphBorder = isDark
        ? AppColors.professionSkillDarkIconBorder
        : AppColors.professionSkillLightIconBorder;
    final glyphColor = isDark
        ? AppColors.professionSkillDarkIconColor
        : AppColors.professionSkillLightIconColor;
    final progressTrack = isDark
        ? AppColors.professionSkillDarkTrack
        : AppColors.professionSkillLightTrack;
    final xp = controller.skillXp(skill.id);
    final isTreeRoot = skill.parentSkillId == null;
    final title = strings.presetName(skill.presetKey, skill.name);
    final iconAsset = professionSkillIconAsset(skill.name);
    final level = SkillCurve.levelFor(xp);
    final progress = SkillCurve.progressFor(xp);
    final progressOutOfHundred = (progress * 100).round();

    return Tooltip(
      message: '$title · ${strings.xpValue(xp)}',
      child: Material(
        color: tileBackground,
        borderRadius: BorderRadius.circular(AppSizes.scale(11)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SkillPage(skillId: skill.id),
            ),
          ),
          borderRadius: BorderRadius.circular(AppSizes.scale(11)),
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppSizes.minimumInteractiveDimension,
            ),
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSizes.scale(8),
              AppSizes.scale(7),
              AppSizes.scale(4),
              AppSizes.scale(7),
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSizes.scale(11)),
              border: Border.all(color: tileBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: AppSizes.scale(22),
                  height: AppSizes.scale(22),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: glyphBackground,
                    borderRadius: BorderRadius.circular(AppSizes.scale(7)),
                    border: Border.all(color: glyphBorder),
                  ),
                  child: AppSvgIcon(
                    iconAsset,
                    size: AppSizes.scale(13),
                    color: glyphColor,
                  ),
                ),
                AppSizes.gapW6,
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: titleColor,
                              fontSize: 10,
                              height: 1.15,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Level $level',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: metaColor, fontSize: 9),
                            ),
                          ),
                          Text(
                            '$progressOutOfHundred/100',
                            textDirection: TextDirection.ltr,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: valueColor,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      AppProgressBar(
                        value: progress,
                        height: AppSizes.scale(3),
                        trackColor: progressTrack,
                        gradient: const LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            AppColors.professionSkillProgressStart,
                            AppColors.professionSkillProgressEnd,
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: AppSizes.scale(2)),
                ProfessionOptionsMenu(
                  tooltip: strings.commonRename,
                  size: 24,
                  showBorder: false,
                  items: [
                    if (isTreeRoot)
                      ProfessionMenuOption(
                        value: 'tree',
                        label: strings.skillTreeTitle,
                        icon: Icons.account_tree_outlined,
                      ),
                    ProfessionMenuOption(
                      value: 'rename',
                      label: strings.commonRename,
                      icon: Icons.edit_outlined,
                    ),
                    ProfessionMenuOption(
                      value: 'delete',
                      label: strings.commonDelete,
                      icon: Icons.delete_outline,
                      isDestructive: true,
                    ),
                  ],
                  onSelected: (action) {
                    switch (action) {
                      case 'tree':
                        onOpenTree();
                        return;
                      case 'rename':
                        onRename();
                        return;
                      case 'delete':
                        onDelete();
                        return;
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ProfessionAddSkillButton extends StatelessWidget {
  const ProfessionAddSkillButton({
    required this.label,
    required this.onTap,
    super.key,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark
        ? AppColors.professionSkillDarkIconBackground
        : AppColors.professionSkillLightIconBackground;
    final border = isDark
        ? AppColors.professionSkillDarkIconBorder
        : AppColors.professionSkillLightIconBorder;
    final fg = isDark
        ? AppColors.professionSkillDarkIconColor
        : AppColors.professionSkillLightIconColor;
    final radius = BorderRadius.circular(AppSizes.scale(9));

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: RoundedRectangleBorder(borderRadius: radius),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSizes.scale(10),
            vertical: AppSizes.scale(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: AppSizes.scale(14), color: fg),
              SizedBox(width: AppSizes.scale(4)),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProfessionMenuOption {
  const ProfessionMenuOption({
    required this.value,
    required this.label,
    required this.icon,
    this.isDestructive = false,
  }) : isDivider = false;

  const ProfessionMenuOption.divider()
    : value = '',
      label = '',
      icon = Icons.more_horiz,
      isDestructive = false,
      isDivider = true;

  final String value;
  final String label;
  final IconData icon;
  final bool isDestructive;
  final bool isDivider;
}

class ProfessionOptionsMenu extends StatelessWidget {
  const ProfessionOptionsMenu({
    required this.tooltip,
    required this.items,
    required this.onSelected,
    this.size = 30,
    this.showBorder = true,
    super.key,
  });

  final String tooltip;
  final List<ProfessionMenuOption> items;
  final ValueChanged<String> onSelected;
  final double size;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final buttonBg = showBorder
        ? (isDark
              ? AppColors.professionSkillDarkIconBackground
              : AppColors.professionSkillLightIconBackground)
        : Colors.transparent;
    final buttonBorder = isDark
        ? AppColors.professionSkillDarkIconBorder
        : AppColors.professionSkillLightIconBorder;
    final iconColor = isDark
        ? AppColors.professionSkillDarkIconColor
        : AppColors.professionSkillLightIconColor;
    final menuBg = isDark
        ? ProfessionScreenColors.professionGroupDarkBackground
        : ProfessionScreenColors.professionGroupLightBackground;
    final menuBorder = isDark
        ? ProfessionScreenColors.professionGroupDarkBorder
        : ProfessionScreenColors.professionGroupLightBorder;
    final textColor = isDark
        ? ProfessionScreenColors.professionGroupDarkTitle
        : ProfessionScreenColors.professionGroupLightTitle;
    final errorColor = Theme.of(context).colorScheme.error;

    return PopupMenuButton<String>(
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      elevation: 8,
      color: menuBg,
      offset: Offset(0, AppSizes.scale(size + 4)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.scale(12)),
        side: BorderSide(color: menuBorder),
      ),
      onSelected: onSelected,
      itemBuilder: (_) => items
          .map<PopupMenuEntry<String>>((item) {
            if (item.isDivider) {
              return const PopupMenuDivider(height: 8);
            }
            return PopupMenuItem<String>(
              value: item.value,
              height: AppSizes.scale(42),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    item.icon,
                    size: AppSizes.scale(17),
                    color: item.isDestructive ? errorColor : iconColor,
                  ),
                  SizedBox(width: AppSizes.scale(10)),
                  Flexible(
                    child: Text(
                      item.label,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: item.isDestructive ? errorColor : textColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            );
          })
          .toList(growable: false),
      child: Container(
        width: AppSizes.scale(size),
        height: AppSizes.scale(size),
        decoration: BoxDecoration(
          color: buttonBg,
          borderRadius: BorderRadius.circular(AppSizes.scale(8)),
          border: showBorder ? Border.all(color: buttonBorder) : null,
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.more_vert_rounded,
          size: AppSizes.scale(showBorder ? 17 : 16),
          color: iconColor,
        ),
      ),
    );
  }
}
