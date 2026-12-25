import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_font_sizes.dart';
import 'package:life_game/core/theme/app_theme.dart';

class OnboardingPageContent extends StatelessWidget {
  const OnboardingPageContent({
    required this.title,
    required this.description,
    required this.children,
    super.key,
  });

  final String title;
  final String description;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSizes.gapH8,
          Text(
            title,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: context.palette.onSurface,
              fontSize: AppFontSizes.onboardingTitle,
              fontWeight: FontWeight.w700,
              height: 1.24,
            ),
          ),
          AppSizes.gapH12,
          Text(
            description,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.palette.muted,
              fontSize: AppSizes.font(13, min: 13, max: 13),
              height: 1.45,
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}
