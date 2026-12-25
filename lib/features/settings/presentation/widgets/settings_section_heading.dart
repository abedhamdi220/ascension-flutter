import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';

class SettingsSectionHeading extends StatelessWidget {
  const SettingsSectionHeading({
    required this.title,
    required this.icon,
    super.key,
  });

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badgeBg = isDark
        ? AppColors.skillTreeNodeIconBackground
        : AppColors.professionSkillLightIconBackground;
    final badgeBorder = isDark
        ? AppColors.skillTreeRingDarkBorder
        : AppColors.professionSkillLightIconBorder;
    final badgeIcon = isDark
        ? AppColors.foundationSkillDarkIcon
        : AppColors.professionSkillLightIconColor;
    return Padding(
      padding: EdgeInsets.only(bottom: AppSizes.s8),
      child: Row(
        children: [
          Container(
            width: AppSizes.scale(32),
            height: AppSizes.scale(32),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(AppSizes.radiusInput),
              border: Border.all(color: badgeBorder),
            ),
            child: Icon(icon, size: AppSizes.iconS, color: badgeIcon),
          ),
          SizedBox(width: AppSizes.s10),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: isDark
                    ? AppColors.focusSchulteStatDarkForeground
                    : AppColors.skillTreeHeroLightTitle,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
