import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';

class PlanPriorityBadge extends StatelessWidget {
  const PlanPriorityBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark
        ? AppColors.planTaskDarkSurface
        : AppColors.planTaskLightSurface;
    final border = isDark
        ? AppColors.planTaskDarkBorder
        : AppColors.planTaskLightBorder;
    final foreground = isDark
        ? AppColors.planTaskDarkMuted
        : AppColors.planTaskLightMuted;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.scale(10),
        vertical: AppSizes.scale(5),
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: foreground,
          fontSize: AppSizes.scale(9),
          height: 1,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
