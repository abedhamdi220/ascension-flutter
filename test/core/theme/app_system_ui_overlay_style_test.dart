import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_system_ui_overlay_style.dart';

void main() {
  group('AppSystemUiOverlayStyle', () {
    test(
      'keeps status icons theme-aware and delegates Android navigation bar',
      () {
        final style = AppSystemUiOverlayStyle.forPalette(
          palette: AppColors.light,
          isDark: false,
        );

        expect(style.statusBarColor, Colors.transparent);
        expect(style.statusBarIconBrightness, Brightness.dark);
        expect(style.systemNavigationBarColor, isNull);
        expect(style.systemNavigationBarIconBrightness, isNull);
        expect(style.systemNavigationBarDividerColor, isNull);
        expect(style.systemNavigationBarContrastEnforced, isNull);
        expect(style.systemStatusBarContrastEnforced, isFalse);
      },
    );

    test(
      'uses light status icons and delegates navigation bar in dark mode',
      () {
        final style = AppSystemUiOverlayStyle.forPalette(
          palette: AppColors.dark,
          isDark: true,
        );

        expect(style.statusBarColor, Colors.transparent);
        expect(style.statusBarIconBrightness, Brightness.light);
        expect(style.systemNavigationBarColor, isNull);
        expect(style.systemNavigationBarIconBrightness, isNull);
        expect(style.systemNavigationBarDividerColor, isNull);
        expect(style.systemNavigationBarContrastEnforced, isNull);
        expect(style.systemStatusBarContrastEnforced, isFalse);
      },
    );

    test('uses light status icons over Profile cover in both app themes', () {
      for (final entry in <(AppPalette, bool)>[
        (AppColors.light, false),
        (AppColors.dark, true),
      ]) {
        final style = AppSystemUiOverlayStyle.forDarkBackdrop(
          palette: entry.$1,
          isDark: entry.$2,
        );

        expect(style.statusBarIconBrightness, Brightness.light);
        expect(style.statusBarBrightness, Brightness.dark);
        expect(style.systemNavigationBarColor, isNull);
        expect(style.systemNavigationBarIconBrightness, isNull);
      }
    });
  });
}
