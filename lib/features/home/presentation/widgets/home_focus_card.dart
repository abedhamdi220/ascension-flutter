import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/attention_bar.dart';

class FocusCard extends StatelessWidget {
  const FocusCard({
    required this.attention,
    required this.displayedAttention,
    required this.zoneName,
    required this.onSpend,
    required this.onRecover,
    super.key,
  });

  final double attention;
  final int displayedAttention;
  final String zoneName;
  final VoidCallback? onSpend;
  final VoidCallback? onRecover;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final p = context.palette;
    final isLight = Theme.of(context).brightness == Brightness.light;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.s12,
        vertical: AppSizes.scale(11),
      ),
      decoration: BoxDecoration(
        color: isLight ? AppColors.homeFocusLightBackground : null,
        gradient: isLight
            ? null
            : const LinearGradient(
                begin: Alignment.bottomLeft,
                end: Alignment.topRight,
                colors: [
                  AppColors.homeFocusDarkStart,
                  AppColors.homeFocusDarkEnd,
                ],
              ),
        borderRadius: BorderRadius.circular(AppSizes.scale(16)),
        border: Border.all(
          color: isLight
              ? AppColors.homeFocusLightBorder
              : AppColors.homeFocusDarkBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      strings.homeCurrentState.toUpperCase(),
                      maxLines: 1,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: isLight
                            ? AppColors.homeFocusLightLabel
                            : AppColors.homeFocusDarkLabel,
                        fontWeight: FontWeight.w700,
                        fontSize: AppSizes.font(8, min: 8, max: 9),
                        letterSpacing: 1.7,
                      ),
                    ),
                    SizedBox(height: AppSizes.s4),
                    Text(
                      '${strings.homeFocus} · $zoneName',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: isLight
                            ? AppColors.homeFocusLightTitle
                            : p.onSurface,
                        fontSize: AppSizes.font(11, min: 10, max: 11),
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: AppSizes.s8),
              Row(
                textDirection: TextDirection.ltr,
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '$displayedAttention',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontFamily: AppFontFamilies.brand,
                      color: isLight
                          ? AppColors.homeFocusLightScore
                          : AppColors.homeFocusDarkScore,
                      fontSize: AppSizes.font(23, min: 22, max: 24),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    ' /100',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: p.muted,
                      fontSize: AppSizes.font(10, min: 9, max: 10),
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: AppSizes.s6),
          AttentionBar(
            value: attention,
            barHeight: AppSizes.scale(8),
            segmentGap: AppSizes.scale(3),
            segmentRadius: AppSizes.radiusPill,
            markerHeight: AppSizes.scale(18),
            markerWidth: AppSizes.scale(3),
            markerTop: 0,
            markerRadius: AppSizes.scale(2),
          ),
          SizedBox(height: AppSizes.s4),
          // The application uses an English LTR layout: Spend is the
          // leading action and Recover follows it. Callback ownership remains
          // unchanged; this only removes the forced RTL row direction.
          Row(
            textDirection: TextDirection.ltr,
            children: [
              Expanded(
                child: FocusCardActionButton(
                  label: strings.homeSpendFocus,
                  onPressed: onSpend,
                  backgroundColor: isLight
                      ? AppColors.homeFocusLightButton
                      : AppColors.homeFocusDarkButton,
                  foregroundColor: isLight
                      ? AppColors.homeFocusLightButtonText
                      : AppColors.homeFocusDarkButtonText,
                  borderColor: isLight
                      ? AppColors.homeFocusLightButtonBorder
                      : AppColors.homeFocusDarkButtonBorder,
                  disabledBackgroundColor: p.outline,
                  disabledForegroundColor: p.muted,
                ),
              ),
              SizedBox(width: AppSizes.scale(7)),
              Expanded(
                child: FocusCardActionButton(
                  label: strings.homeRecoverFocus,
                  onPressed: onRecover,
                  backgroundColor: isLight
                      ? AppColors.homeFocusLightOutlineButton
                      : AppColors.homeFocusDarkStart,
                  foregroundColor: isLight
                      ? AppColors.homeFocusLightButtonText
                      : AppColors.homeFocusDarkOutlineText,
                  borderColor: isLight
                      ? AppColors.homeFocusLightButtonBorder
                      : AppColors.homeFocusDarkButtonBorder,
                  disabledBackgroundColor: isLight
                      ? AppColors.homeFocusLightOutlineButton
                      : AppColors.homeFocusDarkStart,
                  disabledForegroundColor: p.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class FocusCardActionButton extends StatelessWidget {
  const FocusCardActionButton({
    required this.label,
    required this.onPressed,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.borderColor,
    required this.disabledBackgroundColor,
    required this.disabledForegroundColor,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;
  final Color disabledBackgroundColor;
  final Color disabledForegroundColor;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final palette = context.palette;
    final visualHeight = math
        .max(
          AppSizes.scale(34),
          MediaQuery.textScalerOf(context).scale(10) + AppSizes.s10,
        )
        .toDouble();
    final hitHeight = math
        .max(AppSizes.minimumInteractiveDimension, visualHeight)
        .toDouble();
    final radius = BorderRadius.circular(AppSizes.scale(10));

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onPressed,
          borderRadius: radius,
          child: SizedBox(
            height: hitHeight,
            child: Center(
              child: Ink(
                width: double.infinity,
                height: visualHeight,
                decoration: BoxDecoration(
                  color: enabled ? backgroundColor : disabledBackgroundColor,
                  borderRadius: radius,
                  border: Border.all(
                    color: enabled ? borderColor : palette.outline,
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSizes.scale(7)),
                  child: Center(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: enabled
                            ? foregroundColor
                            : disabledForegroundColor,
                        fontSize: AppSizes.font(10, min: 9, max: 10),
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
    );
  }
}
