import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/theme/app_theme.dart';

class OnboardingDots extends StatelessWidget {
  const OnboardingDots({required this.activeIndex, super.key});

  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      label: AppStrings.instance.onboardingStep(activeIndex + 1),
      value: '${activeIndex + 1} of 3',
      child: ExcludeSemantics(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (index) {
            final active = index == activeIndex;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              width: active ? AppSizes.s24 : AppSizes.s8,
              height: AppSizes.s8,
              margin: EdgeInsets.symmetric(horizontal: AppSizes.scale(3)),
              decoration: BoxDecoration(
                color: active ? palette.primary : palette.outline,
                borderRadius: BorderRadius.circular(AppSizes.radiusPill),
              ),
            );
          }),
        ),
      ),
    );
  }
}
