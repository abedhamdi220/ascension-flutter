import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';

class PlanAddGoalFab extends StatelessWidget {
  const PlanAddGoalFab({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final foreground = isDark
        ? AppColors.skillSessionEndText
        : AppColors.planHeroDarkOverlayEnd;
    final radius = BorderRadius.circular(AppSizes.scale(28));

    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.navigationDarkActive,
              AppColors.businessCtaDarkEnd,
            ],
          ),
          borderRadius: radius,
          border: Border.all(color: AppColors.businessCtaDarkBorder),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.38),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: radius,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppSizes.minimumInteractiveDimension,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: AppSizes.s20,
              vertical: AppSizes.scale(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add, size: 20, color: foreground),
                AppSizes.gapW8,
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    softWrap: true,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: foreground,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
