import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';

class AppFocusPrimaryButton extends StatelessWidget {
  const AppFocusPrimaryButton({
    required this.label,
    required this.onPressed,
    this.loading = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final gradient = isLight
        ? AppColors.focusButtonLightGradient
        : AppColors.focusButtonDarkGradient;
    final border = isLight
        ? AppColors.focusButtonLightBorder
        : AppColors.focusButtonDarkBorder;
    final foreground = isLight
        ? AppColors.focusButtonLightText
        : AppColors.focusButtonDarkText;
    final shadow = isLight
        ? AppColors.focusButtonLightShadow
        : AppColors.focusButtonDarkShadow;
    final radius = BorderRadius.circular(AppSizes.scale(12));
    final hasAction = onPressed != null;
    final enabled = hasAction && !loading;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Opacity(
        // Loading is an active operation, not a disabled visual state.
        opacity: loading || hasAction ? 1 : 0.45,
        child: Material(
          color: AppColors.focusPanelDarkBackground.withValues(alpha: 0),
          borderRadius: radius,
          child: Ink(
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: radius,
              border: Border.all(color: border),
              boxShadow: [
                BoxShadow(
                  color: shadow,
                  offset: Offset(0, AppSizes.scale(5)),
                  blurRadius: AppSizes.scale(14),
                ),
              ],
            ),
            child: InkWell(
              onTap: enabled ? onPressed : null,
              borderRadius: radius,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: AppSizes.buttonHeight),
                child: SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppSizes.s12,
                      vertical: AppSizes.s8,
                    ),
                    child: Center(
                      child: loading
                          ? AppButtonLoadingIndicator(
                              color: foreground,
                              size: AppSizes.scale(18),
                            )
                          : Text(
                              label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              softWrap: true,
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    color: foreground,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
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

class AppFocusSecondaryButton extends StatelessWidget {
  const AppFocusSecondaryButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final background = isLight
        ? AppColors.focusButtonLightSecondaryBackground
        : AppColors.focusButtonDarkSecondaryBackground;
    final border = isLight
        ? AppColors.focusButtonLightSecondaryBorder
        : AppColors.focusButtonDarkSecondaryBorder;
    final foreground = isLight
        ? AppColors.focusButtonLightSecondaryText
        : AppColors.focusButtonDarkSecondaryText;
    final radius = BorderRadius.circular(AppSizes.scale(12));
    final enabled = onPressed != null;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: Container(
          decoration: BoxDecoration(
            color: background,
            borderRadius: radius,
            border: Border.all(color: border, width: AppSizes.scale(1.5)),
          ),
          child: Material(
            color: background.withValues(alpha: 0),
            borderRadius: radius,
            child: InkWell(
              onTap: onPressed,
              borderRadius: radius,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: AppSizes.buttonHeight),
                child: SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppSizes.s12,
                      vertical: AppSizes.s8,
                    ),
                    child: Center(
                      child: Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        softWrap: true,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: foreground,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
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
