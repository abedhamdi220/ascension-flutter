import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';

/// Theme composition used only by the onboarding flow.
abstract final class OnboardingTheme {
  static AppPalette paletteFor(Brightness brightness) =>
      brightness == Brightness.light
      ? AppColors.onboardingLight
      : AppColors.onboardingDark;

  static ThemeData build(ThemeData baseTheme, AppPalette palette) {
    final isLight = baseTheme.brightness == Brightness.light;
    final inputFill = isLight
        ? AppColors.onboardingLightInputFill
        : AppColors.onboardingDarkInputFill;
    final inputOutline = isLight
        ? AppColors.onboardingLightInputOutline
        : AppColors.onboardingDarkInputOutline;
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.scale(11)),
      borderSide: BorderSide(color: inputOutline),
    );
    final focusedInputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.scale(11)),
      borderSide: BorderSide(color: palette.primary, width: 1.5),
    );

    final onboardingTextTheme = baseTheme.textTheme.apply(
      bodyColor: palette.onSurface,
      displayColor: palette.onSurface,
    );

    return baseTheme.copyWith(
      scaffoldBackgroundColor: palette.background,
      canvasColor: palette.background,
      colorScheme: baseTheme.colorScheme.copyWith(
        primary: palette.primary,
        onPrimary: palette.onPrimary,
        secondary: palette.gold,
        onSecondary: palette.onPrimary,
        surface: palette.surface,
        onSurface: palette.onSurface,
        onSurfaceVariant: palette.muted,
        outline: palette.outline,
      ),
      textTheme: onboardingTextTheme,
      datePickerTheme: AppTheme.buildDatePickerTheme(
        palette,
        onboardingTextTheme,
      ),
      extensions: [palette],
      inputDecorationTheme: baseTheme.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: inputFill,
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSizes.s12,
          vertical: AppSizes.s12,
        ),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: focusedInputBorder,
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.scale(11)),
          borderSide: BorderSide(color: palette.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.scale(11)),
          borderSide: BorderSide(color: palette.danger, width: 1.5),
        ),
        hintStyle: baseTheme.textTheme.bodyLarge?.copyWith(
          color: palette.muted,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: palette.onPrimary,
          minimumSize: Size.fromHeight(AppSizes.buttonHeight),
          padding: EdgeInsets.symmetric(
            horizontal: AppSizes.s16,
            vertical: AppSizes.s12,
          ),
          elevation: 0,
          shadowColor: Colors.transparent,
          textStyle: baseTheme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.scale(12)),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.gold,
          padding: EdgeInsets.symmetric(
            horizontal: AppSizes.s8,
            vertical: AppSizes.s8,
          ),
        ),
      ),
    );
  }
}
