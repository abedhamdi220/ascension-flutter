import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_system_ui_overlay_style.dart';
import 'package:life_game/core/theme/app_text_theme.dart';

abstract final class AppTheme {
  static double? _cachedScaleFactor;
  static ThemeData? _cachedDark;
  static ThemeData? _cachedLight;

  static void _ensureThemeCacheMatchesCurrentScale() {
    final currentScale = AppSizes.scaleFactor;
    if (_cachedScaleFactor == currentScale) return;

    _cachedScaleFactor = currentScale;
    _cachedDark = null;
    _cachedLight = null;
  }

  static ThemeData get dark {
    _ensureThemeCacheMatchesCurrentScale();
    return _cachedDark ??= _build(AppColors.dark, Brightness.dark);
  }

  static ThemeData get light {
    _ensureThemeCacheMatchesCurrentScale();
    return _cachedLight ??= _build(AppColors.light, Brightness.light);
  }

  static DatePickerThemeData buildDatePickerTheme(
    AppPalette p,
    TextTheme textTheme,
  ) {
    final overlay = p.gold.withValues(alpha: 0.12);

    final selectedDayForeground = p.surface.computeLuminance() < 0.5
        ? p.onPrimary
        : p.onSurface;
    final selectedDayShape = WidgetStatePropertyAll<OutlinedBorder?>(
      const StadiumBorder(),
    );

    return DatePickerThemeData(
      backgroundColor: p.surface,
      elevation: 8,
      shadowColor: AppColors.black.withValues(alpha: 0.28),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusCard),
        side: BorderSide(color: p.outline),
      ),
      headerBackgroundColor: p.surface,
      headerForegroundColor: p.onSurface,
      headerHeadlineStyle: textTheme.titleLarge?.copyWith(
        color: p.onSurface,
        fontWeight: FontWeight.w700,
      ),
      headerHelpStyle: textTheme.labelSmall?.copyWith(color: p.muted),
      weekdayStyle: textTheme.labelSmall?.copyWith(
        color: p.muted,
        fontWeight: FontWeight.w600,
      ),
      dayStyle: textTheme.bodyMedium?.copyWith(color: p.onSurface),
      dayForegroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.disabled)) {
          return p.muted.withValues(alpha: 0.48);
        }
        if (states.contains(WidgetState.selected)) {
          return selectedDayForeground;
        }
        return p.onSurface;
      }),
      dayBackgroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.selected)) return p.gold;
        return null;
      }),
      dayOverlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.pressed) ||
            states.contains(WidgetState.focused) ||
            states.contains(WidgetState.hovered)) {
          return overlay;
        }
        return null;
      }),
      dayShape: selectedDayShape,
      todayForegroundColor: WidgetStatePropertyAll(selectedDayForeground),
      todayBackgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      todayBorder: BorderSide(color: p.gold, width: AppSizes.borderWidthStrong),
      yearStyle: textTheme.bodyMedium,
      yearForegroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.disabled)) {
          return p.muted.withValues(alpha: 0.48);
        }
        if (states.contains(WidgetState.selected)) {
          return selectedDayForeground;
        }
        return p.onSurface;
      }),
      yearBackgroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.selected)) return p.gold;
        return null;
      }),
      yearOverlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.pressed) ||
            states.contains(WidgetState.focused) ||
            states.contains(WidgetState.hovered)) {
          return overlay;
        }
        return null;
      }),
      yearShape: selectedDayShape,
      dividerColor: p.outline,
      subHeaderForegroundColor: p.muted,
      toggleButtonTextStyle: textTheme.labelSmall?.copyWith(
        color: p.primary,
        fontWeight: FontWeight.w600,
      ),
      cancelButtonStyle: TextButton.styleFrom(
        foregroundColor: p.muted,
        textStyle: textTheme.labelLarge,
        overlayColor: overlay,
      ),
      confirmButtonStyle: TextButton.styleFrom(
        foregroundColor: p.primary,
        textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        overlayColor: overlay,
      ),
    );
  }

  static ThemeData _build(AppPalette p, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.primary,
      onPrimary: p.onPrimary,
      secondary: p.gold,
      onSecondary: p.onPrimary,
      error: p.danger,
      onError: p.onDanger,
      surface: p.surface,
      onSurface: p.onSurface,
      onSurfaceVariant: p.muted,
      outline: p.outline,
      outlineVariant: p.outline,
    );

    final textTheme = AppTextTheme.build(p);
    final datePickerTheme = buildDatePickerTheme(p, textTheme);
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusButton),
    );
    final goldOverlay = p.gold.withValues(alpha: 0.12);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      primaryColor: p.primary,
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: p.background,
      fontFamily: AppFontFamilies.body,
      textTheme: textTheme,
      extensions: [p],
      splashFactory: InkSparkle.splashFactory,
      hoverColor: goldOverlay,
      focusColor: goldOverlay,
      highlightColor: p.gold.withValues(alpha: 0.08),
      iconTheme: IconThemeData(color: p.muted, size: AppSizes.iconM),
      primaryIconTheme: IconThemeData(color: p.onSurface, size: AppSizes.iconM),
      dividerTheme: DividerThemeData(
        color: p.outline,
        thickness: AppSizes.borderWidth,
        space: AppSizes.borderWidth,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: p.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: AppSizes.appBarHeight,
        titleSpacing: AppSizes.s16,
        centerTitle: false,
        // AppBar uses its own AnnotatedRegion. Set this explicitly because a
        // transparent AppBar cannot reliably infer system-icon contrast from
        // its background color; the active app palette is the source of truth.
        systemOverlayStyle: AppSystemUiOverlayStyle.forPalette(
          palette: p,
          isDark: brightness == Brightness.dark,
        ),
        shape: Border(
          bottom: BorderSide(
            color: brightness == Brightness.dark
                ? AppColors.appBarDarkBorderHighlight
                : AppColors.navigationLightBorder,
            width: AppSizes.borderWidth,
          ),
        ),
        titleTextStyle: AppTextTheme.brand(
          size: 21,
          color: p.onSurface,
          letterSpacing: 0.05,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusCard),
          side: BorderSide(color: p.outline, width: AppSizes.borderWidth),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.gold,
          foregroundColor: p.onPrimary,
          disabledBackgroundColor: p.outline,
          disabledForegroundColor: p.muted,
          elevation: 2,
          shadowColor: AppColors.black.withValues(alpha: 0.24),
          side: BorderSide(color: p.goldGradient.colors.first),
          overlayColor: p.onPrimary.withValues(alpha: 0.09),
          minimumSize: Size.fromHeight(AppSizes.buttonHeight),
          padding: EdgeInsets.symmetric(
            horizontal: AppSizes.s16,
            vertical: AppSizes.s12,
          ),
          textStyle: textTheme.labelLarge,
          shape: controlShape,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.gold,
          foregroundColor: p.onPrimary,
          disabledBackgroundColor: p.outline,
          disabledForegroundColor: p.muted,
          elevation: 2,
          shadowColor: AppColors.black.withValues(alpha: 0.24),
          side: BorderSide(color: p.goldGradient.colors.first),
          overlayColor: p.onPrimary.withValues(alpha: 0.09),
          minimumSize: Size.fromHeight(AppSizes.buttonHeight),
          textStyle: textTheme.labelLarge,
          shape: controlShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.primary,
          backgroundColor: brightness == Brightness.dark
              ? AppColors.darkOutlineButtonBackground
              : AppColors.lightOutlineButtonBackground,
          disabledForegroundColor: p.muted,
          minimumSize: Size.fromHeight(AppSizes.buttonHeight),
          textStyle: textTheme.labelLarge,
          side: BorderSide(
            color: brightness == Brightness.dark
                ? AppColors.darkOutlineButtonBorder
                : AppColors.lightOutlineButtonBorder,
            width: AppSizes.borderWidth,
          ),
          overlayColor: goldOverlay,
          shape: controlShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primary,
          disabledForegroundColor: p.muted,
          textStyle: textTheme.labelLarge,
          overlayColor: goldOverlay,
          shape: controlShape,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: p.muted,
          disabledForegroundColor: p.outline,
          hoverColor: goldOverlay,
          focusColor: goldOverlay,
          overlayColor: goldOverlay,
          minimumSize: const Size.square(AppSizes.minimumInteractiveDimension),
          padding: EdgeInsets.all(AppSizes.s8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusInput),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.gold,
        foregroundColor: p.onPrimary,
        disabledElevation: 0,
        elevation: 4,
        focusElevation: 5,
        hoverElevation: 5,
        highlightElevation: 2,
        extendedPadding: EdgeInsets.symmetric(horizontal: AppSizes.s20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.gold,
        selectionColor: p.gold.withValues(alpha: 0.26),
        selectionHandleColor: p.gold,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: brightness == Brightness.dark
            ? AppColors.darkInputFill
            : AppColors.lightInputFill,
        contentPadding: EdgeInsets.all(AppSizes.s12),
        hintStyle: textTheme.bodyLarge?.copyWith(color: p.muted),
        labelStyle: textTheme.bodyMedium?.copyWith(color: p.muted),
        border: _inputBorder(p.outline),
        enabledBorder: _inputBorder(p.outline),
        focusedBorder: _inputBorder(p.primary, strong: true),
        errorBorder: _inputBorder(p.danger),
        focusedErrorBorder: _inputBorder(p.danger, strong: true),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: brightness == Brightness.dark
            ? AppColors.darkChipBackground
            : AppColors.lightChipBackground,
        selectedColor: brightness == Brightness.dark
            ? AppColors.darkChipSelectedBackground
            : AppColors.lightChipSelectedBackground,
        labelStyle: textTheme.labelSmall?.copyWith(
          color: brightness == Brightness.dark
              ? AppColors.darkChipText
              : AppColors.lightChipText,
        ),
        secondaryLabelStyle: textTheme.labelSmall?.copyWith(
          color: brightness == Brightness.dark
              ? AppColors.darkChipSelectedText
              : AppColors.lightChipSelectedText,
        ),
        side: BorderSide(
          color: brightness == Brightness.dark
              ? AppColors.darkChipBorder
              : AppColors.lightChipBorder,
        ),
        shape: const StadiumBorder(),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? p.gold
              : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(p.onPrimary),
        side: BorderSide(color: p.outline, width: AppSizes.borderWidthStrong),
        shape: const CircleBorder(),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.gold : p.muted,
        ),
        overlayColor: WidgetStatePropertyAll(goldOverlay),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.muted,
        textColor: p.onSurface,
        contentPadding: EdgeInsets.symmetric(horizontal: AppSizes.s16),
        minVerticalPadding: AppSizes.s8,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStatePropertyAll(p.onPrimary),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? p.primary : p.outline,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.gold,
        linearTrackColor: p.track,
        circularTrackColor: p.track,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        modalBackgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: p.outline,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSizes.radiusSheet),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusCard),
          side: BorderSide(color: p.outline),
        ),
        titleTextStyle: textTheme.titleMedium,
        contentTextStyle: textTheme.bodyMedium,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.cardBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shadowColor: AppColors.black.withValues(
          alpha: brightness == Brightness.dark ? 0.36 : 0.14,
        ),
        position: PopupMenuPosition.under,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.scale(12)),
          side: BorderSide(color: p.cardBorder, width: AppSizes.borderWidth),
        ),
        textStyle: textTheme.bodyMedium?.copyWith(
          color: p.onSurface,
          fontWeight: FontWeight.w600,
        ),
        labelTextStyle: WidgetStatePropertyAll(
          textTheme.bodyMedium?.copyWith(
            color: p.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      datePickerTheme: datePickerTheme,
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: p.surface,
          border: Border.all(color: p.outline),
          borderRadius: BorderRadius.circular(AppSizes.radiusInput),
        ),
        textStyle: textTheme.bodySmall?.copyWith(color: p.onSurface),
        waitDuration: const Duration(milliseconds: 450),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.surface,
        contentTextStyle: textTheme.bodyMedium,
        actionTextColor: p.primary,
        disabledActionTextColor: p.muted,
        closeIconColor: p.muted,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusInput),
          side: BorderSide(color: p.outline),
        ),
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, {bool strong = false}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusInput),
      borderSide: BorderSide(
        color: color,
        width: strong ? AppSizes.borderWidthStrong : AppSizes.borderWidth,
      ),
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}
