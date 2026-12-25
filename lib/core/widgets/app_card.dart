import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    super.key,
    this.selected = false,
    this.flat = false,
    this.borderColor,
    this.backgroundColor,
    this.radius,
    this.padding,
    this.onTap,
  });

  final Widget child;
  final bool selected;

  /// Matches the flat V11.4 `.cd` card surface (solid fill + single soft shadow).
  final bool flat;
  final Color? borderColor;
  final Color? backgroundColor;
  final double? radius;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardRadius = BorderRadius.circular(radius ?? AppSizes.radiusCard);
    final border =
        borderColor ??
        (selected
            ? palette.primary
            : Color.lerp(palette.outline, palette.primary, 0.30)!);
    final baseSurface = backgroundColor ?? palette.surface;
    final surfaceTint = backgroundColor == null
        ? Color.lerp(palette.surface, palette.primary, 0.10)!
        : backgroundColor!;

    final shadows = flat
        ? [
            BoxShadow(
              color: isDark
                  ? AppColors
                        .focusSchulteStatDarkShadow // #0003
                  : AppColors.focusSchulteStatLightShadow, // #40321D0B
              blurRadius: isDark ? 18 : 15,
              offset: Offset(0, isDark ? 7 : 5),
            ),
            if (selected)
              BoxShadow(
                color: palette.primary.withValues(alpha: 0.125), // #B8955B20
                blurRadius: 0,
                spreadRadius: 2,
              ),
          ]
        : [
            BoxShadow(
              color: AppColors.white.withValues(
                alpha: backgroundColor == null ? 0.045 : 0.035,
              ),
              blurRadius: 0,
              offset: const Offset(0, 1),
            ),
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.20),
              blurRadius: backgroundColor == null ? 26 : 18,
              offset: backgroundColor == null
                  ? const Offset(0, 10)
                  : const Offset(0, 7),
            ),
            if (selected)
              BoxShadow(
                color: palette.primary.withValues(alpha: 0.18),
                blurRadius: 0,
                spreadRadius: 4,
              ),
          ];

    return Container(
      decoration: BoxDecoration(
        borderRadius: cardRadius,
        color: flat ? baseSurface : null,
        gradient: flat
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [baseSurface, surfaceTint],
              ),
        border: Border.all(
          color: border,
          width: selected ? AppSizes.borderWidthStrong : AppSizes.borderWidth,
        ),
        boxShadow: shadows,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: cardRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: onTap == null
                ? const BoxConstraints()
                : const BoxConstraints(
                    minHeight: AppSizes.minimumInteractiveDimension,
                  ),
            child: Padding(
              padding: padding ?? AppSizes.cardPadding,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
