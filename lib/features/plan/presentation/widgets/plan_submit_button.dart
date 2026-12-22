import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';

class PlanSubmitButton extends StatelessWidget {
  const PlanSubmitButton({
    required this.label,
    required this.saving,
    required this.onPressed,
    super.key,
  });

  final String label;
  final bool saving;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = context.palette;
    final radius = BorderRadius.circular(AppSizes.scale(12));
    final foreground = isDark
        ? AppColors.skillSessionEndText
        : AppColors.focusButtonLightText;
    final borderColor = isDark
        ? AppColors.businessCtaDarkBorder
        : AppColors.businessCtaLightBorder;

    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: palette.goldGradient,
          borderRadius: radius,
          border: Border.all(color: borderColor),
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: radius,
          child: Container(
            constraints: const BoxConstraints(
              minWidth: double.infinity,
              minHeight: AppSizes.minimumInteractiveDimension,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: AppSizes.s16,
              vertical: AppSizes.scale(12),
            ),
            alignment: Alignment.center,
            child: saving
                ? AppButtonLoadingIndicator(
                    color: foreground,
                    size: AppSizes.scale(18),
                  )
                : Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: foreground,
                      fontSize: AppSizes.font(15, min: 14, max: 16),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
