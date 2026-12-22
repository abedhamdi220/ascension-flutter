import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';

class FocusPanel extends StatelessWidget {
  const FocusPanel({
    required this.child,
    this.padding,
    this.onTap,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final radius = BorderRadius.circular(AppSizes.radiusCard);
    final background = isLight
        ? AppColors.surfacePanelLightBackground
        : AppColors.surfacePanelDarkBackground;
    final border = isLight
        ? AppColors.surfacePanelLightBorder
        : AppColors.surfacePanelDarkBorder;
    final foreground = isLight
        ? AppColors.surfacePanelLightForeground
        : AppColors.surfacePanelDarkForeground;
    final shadow = isLight
        ? AppColors.cardShadowLight
        : AppColors.cardShadowDark;
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: radius,
        border: Border.all(color: border, width: AppSizes.borderWidth),
        boxShadow: [
          BoxShadow(
            color: shadow,
            offset: Offset(0, AppSizes.scale(isLight ? 5 : 7)),
            blurRadius: AppSizes.scale(isLight ? 15 : 18),
          ),
        ],
      ),
      child: Theme(
        data: theme.copyWith(
          textTheme: theme.textTheme.apply(
            bodyColor: foreground,
            displayColor: foreground,
          ),
        ),
        child: Material(
          color: background.withValues(alpha: 0),
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: IconTheme.merge(
            data: IconThemeData(color: foreground),
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: padding ?? AppSizes.cardPadding,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reuses the app-wide attention scale so Focus screens stay visually
/// consistent with Home and keep marker direction/threshold behavior centralized.
