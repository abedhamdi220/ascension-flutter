import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/theme/app_theme.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  group('V11.4 date picker theme', () {
    testWidgets('dark picker uses the dark surface and gold selection', (
      tester,
    ) async {
      await tester.pumpWidget(
        withScreenUtil((context) => const MaterialApp(home: SizedBox.shrink())),
      );

      final theme = AppTheme.dark.datePickerTheme;
      final palette = AppColors.dark;

      expect(theme.backgroundColor, palette.surface);
      expect(theme.headerBackgroundColor, palette.surface);
      expect(theme.headerForegroundColor, palette.onSurface);
      expect(
        theme.dayBackgroundColor!.resolve({WidgetState.selected}),
        palette.gold,
      );
      expect(
        theme.dayForegroundColor!.resolve({WidgetState.selected}),
        palette.onPrimary,
      );
      expect(
        theme.dayForegroundColor!.resolve({WidgetState.disabled}),
        palette.muted.withValues(alpha: 0.48),
      );
      expect(theme.todayBorder!.color, palette.gold);
      expect(
        theme.cancelButtonStyle!.foregroundColor!.resolve({}),
        palette.muted,
      );
      expect(
        theme.confirmButtonStyle!.foregroundColor!.resolve({}),
        palette.primary,
      );
    });

    testWidgets('light picker uses the light surface and readable day text', (
      tester,
    ) async {
      await tester.pumpWidget(
        withScreenUtil((context) => const MaterialApp(home: SizedBox.shrink())),
      );

      final theme = AppTheme.light.datePickerTheme;
      final palette = AppColors.light;

      expect(theme.backgroundColor, palette.surface);
      expect(theme.headerForegroundColor, palette.onSurface);
      expect(
        theme.dayForegroundColor!.resolve(<WidgetState>{}),
        palette.onSurface,
      );
      expect(
        theme.dayBackgroundColor!.resolve(<WidgetState>{}),
        isNull,
      );
      expect(
        theme.yearBackgroundColor!.resolve({WidgetState.selected}),
        palette.gold,
      );
      expect(
        theme.dayForegroundColor!.resolve({WidgetState.selected}),
        palette.onSurface,
      );
      expect(
        AppTheme.dark.snackBarTheme.actionTextColor,
        AppColors.dark.primary,
      );
      expect(
        AppTheme.light.snackBarTheme.actionTextColor,
        AppColors.light.primary,
      );
      expect(AppTheme.dark.dialogTheme.backgroundColor, AppColors.dark.surface);
      expect(
        AppTheme.light.dialogTheme.backgroundColor,
        AppColors.light.surface,
      );
    });

    testWidgets('custom onboarding palettes keep selected-date contrast', (
      tester,
    ) async {
      await tester.pumpWidget(
        withScreenUtil((context) => const MaterialApp(home: SizedBox.shrink())),
      );

      final darkPalette = AppColors.onboardingDark;
      final darkTheme = AppTheme.buildDatePickerTheme(
        darkPalette,
        AppTextTheme.build(darkPalette),
      );

      expect(darkTheme.backgroundColor, darkPalette.surface);
      expect(
        darkTheme.dayForegroundColor!.resolve({WidgetState.selected}),
        darkPalette.onPrimary,
      );

      final lightPalette = AppColors.onboardingLight;
      final lightTheme = AppTheme.buildDatePickerTheme(
        lightPalette,
        AppTextTheme.build(lightPalette),
      );

      expect(lightTheme.backgroundColor, lightPalette.surface);
      expect(
        lightTheme.dayForegroundColor!.resolve({WidgetState.selected}),
        lightPalette.onSurface,
      );
    });
  });
}
