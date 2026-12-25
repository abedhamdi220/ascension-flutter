import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/theme/app_colors.dart';

/// Builds the Flutter-managed system overlay style from the active app palette.
///
/// Android navigation-bar color and icon appearance are owned by
/// SystemNavigationBarPolicy because light navigation icons are unavailable on
/// API 24–25. Leaving those properties null prevents Flutter AppBars from
/// overwriting the native API-aware fallback.
abstract final class AppSystemUiOverlayStyle {
  static SystemUiOverlayStyle forPalette({
    required AppPalette palette,
    required bool isDark,
  }) {
    final iconBrightness = isDark ? Brightness.light : Brightness.dark;
    final statusBarBrightness = isDark ? Brightness.dark : Brightness.light;

    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: iconBrightness,
      statusBarBrightness: statusBarBrightness,
      // Android navigation-bar appearance is synchronized through the native
      // SystemNavigationBarPolicy channel. Keep these null so AppBar's own
      // AnnotatedRegion cannot undo the API-specific fallback.
      systemNavigationBarColor: null,
      systemNavigationBarIconBrightness: null,
      systemNavigationBarDividerColor: null,
      systemNavigationBarContrastEnforced: null,
      systemStatusBarContrastEnforced: false,
    );
  }

  /// Uses light status-bar icons over Profile's permanently dark cover artwork.
  /// The app navigation-bar appearance still follows the active theme.
  static SystemUiOverlayStyle forDarkBackdrop({
    required AppPalette palette,
    required bool isDark,
  }) {
    return forPalette(palette: palette, isDark: isDark).copyWith(
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    );
  }
}
