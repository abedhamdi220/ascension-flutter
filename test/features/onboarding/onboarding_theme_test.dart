import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/features/onboarding/presentation/theme/onboarding_theme.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  group('OnboardingTheme', () {
    test('selects the matching palette for each brightness', () {
      expect(
        OnboardingTheme.paletteFor(Brightness.light),
        same(AppColors.onboardingLight),
      );
      expect(
        OnboardingTheme.paletteFor(Brightness.dark),
        same(AppColors.onboardingDark),
      );
    });

    testWidgets('builds a light onboarding theme from the supplied palette', (
      tester,
    ) async {
      late ThemeData builtTheme;
      final baseTheme = ThemeData.light();
      final palette = AppColors.onboardingLight;

      await tester.pumpWidget(
        withScreenUtil((_) {
          builtTheme = OnboardingTheme.build(baseTheme, palette);
          return MaterialApp(theme: builtTheme, home: const SizedBox.shrink());
        }),
      );

      expect(builtTheme.scaffoldBackgroundColor, palette.background);
      expect(builtTheme.colorScheme.primary, palette.primary);
      expect(builtTheme.colorScheme.surface, palette.surface);
      expect(
        builtTheme.inputDecorationTheme.fillColor,
        AppColors.onboardingLightInputFill,
      );
      expect(builtTheme.extensions[AppPalette], same(palette));
      expect(AppSizes.scaleFactor, greaterThan(0));
    });

    testWidgets('builds a dark onboarding theme from the supplied palette', (
      tester,
    ) async {
      late ThemeData builtTheme;
      final baseTheme = ThemeData.dark();
      final palette = AppColors.onboardingDark;

      await tester.pumpWidget(
        withScreenUtil((_) {
          builtTheme = OnboardingTheme.build(baseTheme, palette);
          return MaterialApp(theme: builtTheme, home: const SizedBox.shrink());
        }),
      );

      expect(builtTheme.scaffoldBackgroundColor, palette.background);
      expect(builtTheme.colorScheme.primary, palette.primary);
      expect(
        builtTheme.inputDecorationTheme.fillColor,
        AppColors.onboardingDarkInputFill,
      );
      expect(builtTheme.extensions[AppPalette], same(palette));
    });
  });
}
