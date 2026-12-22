import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_font_sizes.dart';

abstract final class AppFontFamilies {
  static const String body = 'IBMPlexSans';

  static const String brand = 'PlayfairDisplay';
}

abstract final class AppTextTheme {
  static TextTheme build(AppPalette p) {
    TextStyle s(
      double size,
      FontWeight weight, {
      Color? color,
      double? height,
    }) {
      return TextStyle(
        fontFamily: AppFontFamilies.body,
        fontSize: size,
        fontWeight: weight,
        color: color ?? p.onSurface,
        height: height,
      );
    }

    TextStyle display(
      double size,
      FontWeight weight, {
      Color? color,
      double? height,
    }) {
      return s(
        size,
        weight,
        color: color,
        height: height,
      ).copyWith(fontFamily: AppFontFamilies.brand, letterSpacing: 0.4);
    }

    return TextTheme(
      headlineLarge: s(AppFontSizes.sessionTimer, FontWeight.w700),
      headlineMedium: display(AppFontSizes.headline, FontWeight.w700),
      headlineSmall: display(AppFontSizes.title, FontWeight.w700),
      titleLarge: display(21, FontWeight.w700),
      titleMedium: s(AppFontSizes.section, FontWeight.w600),
      titleSmall: s(AppFontSizes.bodyLarge, FontWeight.w500),
      bodyLarge: s(AppFontSizes.bodyLarge, FontWeight.w400, height: 1.5),
      bodyMedium: s(AppFontSizes.body, FontWeight.w400, height: 1.5),
      bodySmall: s(AppFontSizes.label, FontWeight.w400, color: p.muted),
      labelLarge: s(AppFontSizes.button, FontWeight.w700),
      labelMedium: s(AppFontSizes.label, FontWeight.w500),
      labelSmall: s(AppFontSizes.caption, FontWeight.w500, color: p.muted),
    );
  }

  static TextStyle brand({
    required double size,
    required Color color,
    double weight = 700,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: AppFontFamilies.brand,
      fontSize: size,
      color: color,
      letterSpacing: letterSpacing,
      fontWeight: weight >= 700 ? FontWeight.w700 : FontWeight.w600,
    );
  }
}
