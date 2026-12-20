import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';

/// Primary action used by Business sheets; matches the V11.4 gold-gradient CTA.
class BusinessPrimaryButton extends StatelessWidget {
  const BusinessPrimaryButton({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(AppSizes.radiusButton);
    final gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? const [AppColors.businessCtaDarkStart, AppColors.businessCtaDarkEnd]
          : const [AppColors.businessCtaLightStart, AppColors.businessCtaLightEnd],
    );
    final borderColor = isDark
        ? AppColors.businessCtaDarkBorder
        : AppColors.businessCtaLightBorder;

    return Opacity(
      opacity: isLoading || onPressed != null ? 1 : 0.62,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.25),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: radius,
              border: Border.all(color: borderColor, width: 1),
            ),
            child: InkWell(
              onTap: isLoading ? null : onPressed,
              borderRadius: radius,
              customBorder: RoundedRectangleBorder(borderRadius: radius),
              child: SizedBox(
                height: AppSizes.buttonHeight,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSizes.s16,
                    vertical: AppSizes.s12,
                  ),
                  child: Center(
                    child: isLoading
                        ? AppButtonLoadingIndicator(
                            color: palette.onPrimary,
                            size: AppSizes.scale(18),
                          )
                        : Text(
                            label,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  color: palette.onPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}