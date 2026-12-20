import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_card.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    super.key,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.iconWidget,
    this.actionLabel,
    this.onAction,
    this.backgroundColor,
    this.borderColor,
    this.radius,
  });

  final String title;
  final String? message;
  final IconData icon;
  final Widget? iconWidget;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? backgroundColor;
  final Color? borderColor;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark
        ? AppColors.businessMoneyDark
        : AppColors.businessMoneyLight;
    final buttonRadius = BorderRadius.circular(AppSizes.radiusButton);
    final buttonGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? const [AppColors.businessCtaDarkStart, AppColors.businessCtaDarkEnd]
          : const [AppColors.businessCtaLightStart, AppColors.businessCtaLightEnd],
    );
    final buttonBorder = isDark
        ? AppColors.businessCtaDarkBorder
        : AppColors.businessCtaLightBorder;

    return AppCard(
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      radius: radius,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(AppSizes.s8),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(AppSizes.scale(16)),
                border: Border.all(
                  color: accent.withValues(alpha: 0.24),
                  width: AppSizes.borderWidth,
                ),
              ),
              child: iconWidget ??
                  Icon(icon, size: AppSizes.iconL, color: accent),
            ),
            AppSizes.gapH12,
            Text(
              title,
              textAlign: TextAlign.center,
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (message != null) ...[
              AppSizes.gapH4,
              Text(
                message!,
                textAlign: TextAlign.center,
                style: text.bodySmall?.copyWith(color: p.muted),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              AppSizes.gapH12,
              Material(
                color: Colors.transparent,
                borderRadius: buttonRadius,
                clipBehavior: Clip.antiAlias,
                child: Ink(
                  decoration: BoxDecoration(
                    gradient: buttonGradient,
                    borderRadius: buttonRadius,
                    border: Border.all(color: buttonBorder, width: 1),
                  ),
                  child: InkWell(
                    onTap: onAction,
                    borderRadius: buttonRadius,
                    customBorder: RoundedRectangleBorder(
                      borderRadius: buttonRadius,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: double.infinity,
                        minHeight: AppSizes.minimumInteractiveDimension,
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSizes.s16,
                          vertical: AppSizes.s8,
                        ),
                        child: Center(
                          child: Text(
                            actionLabel!,
                            textAlign: TextAlign.center,
                            style: text.labelLarge?.copyWith(
                              color: p.onPrimary,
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
            ],
          ],
        ),
      ),
    );
  }
}