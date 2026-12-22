import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';

class OnboardingCycleChip extends StatelessWidget {
  const OnboardingCycleChip({
    required this.number,
    required this.label,
    this.selected = false,
    super.key,
  });

  final String number;
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final background = selected
        ? (isLight
              ? AppColors.onboardingLightCycleSelectedBackground
              : AppColors.onboardingDarkCycleSelectedBackground)
        : (isLight
              ? AppColors.onboardingLightCycleBackground
              : AppColors.onboardingDarkCycleBackground);
    final border = selected
        ? (isLight
              ? AppColors.onboardingLightCycleSelectedBorder
              : AppColors.onboardingDarkCycleSelectedBorder)
        : (isLight
              ? AppColors.onboardingLightCycleBorder
              : AppColors.onboardingDarkCycleBorder);
    final foreground = selected
        ? (isLight
              ? AppColors.onboardingLightCycleSelectedForeground
              : AppColors.onboardingDarkCycleSelectedForeground)
        : (isLight
              ? AppColors.onboardingLightCycleForeground
              : AppColors.onboardingDarkCycleForeground);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(color: border),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSizes.scale(10),
          vertical: AppSizes.scale(5),
        ),
        child: Text(
          '$number · $label',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: foreground,
            fontSize: AppSizes.font(9, min: 9, max: 9),
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
