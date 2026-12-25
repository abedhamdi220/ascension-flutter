import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:life_game/app/app_entry.dart';
import 'package:life_game/app/app_entry_policy.dart';
import 'package:life_game/app/bootstrap/app_dependencies.dart';
import 'package:life_game/app/di/app_providers.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_system_ui_overlay_style.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_backdrop.dart';

class LifeGameApp extends StatelessWidget {
  const LifeGameApp({
    required this.dependencies,
    this.splashAlreadyDisplayed = false,
    super.key,
  });

  final AppDependencies dependencies;
  final bool splashAlreadyDisplayed;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: dependencies.themeController,
      builder: (context, _) {
        final isDarkMode = dependencies.themeController.isDarkMode;
        final themeMode = isDarkMode ? ThemeMode.dark : ThemeMode.light;
        final palette = isDarkMode ? AppColors.dark : AppColors.light;
        final systemUiStyle = AppSystemUiOverlayStyle.forPalette(
          palette: palette,
          isDark: isDarkMode,
        );

        return ScreenUtilInit(
          designSize: const Size(Constants.designWidth, Constants.designHeight),
          minTextAdapt: true,
          builder: (context, child) {
            return MaterialApp(
              title: Constants.appName,
              debugShowCheckedModeBanner: false,
              locale: const Locale('en'),
              supportedLocales: const [Locale('en')],
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: themeMode,
              builder: (context, navigator) => _SystemUiOverlaySync(
                style: systemUiStyle,
                isDark: isDarkMode,
                child: AppProviders(
                  dependencies: dependencies,
                  // Keep this bridge until all dependencies use package:material_ui.
                  // ignore: deprecated_member_use
                  child: MaterialUiCompatibilityBridge(
                    child: Directionality(
                      // The product UI is English and uses LTR layout globally.
                      // Any intentional RTL data visualization must opt in locally.
                      textDirection: TextDirection.ltr,
                      child: AppBackdrop(
                        child: navigator ?? const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              ),
              home: AppEntry(
                skipSplash: splashAlreadyDisplayed,
                initialOnboardingComplete:
                    dependencies.preferences.onboardingComplete,
                initialHasProfile: AppEntryPolicy.hasUsableProfile(
                  dependencies.profileRepository.getCurrent(),
                  dependencies.clock.now(),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _SystemUiOverlaySync extends StatefulWidget {
  const _SystemUiOverlaySync({
    required this.style,
    required this.isDark,
    required this.child,
  });

  final SystemUiOverlayStyle style;
  final bool isDark;
  final Widget child;

  @override
  State<_SystemUiOverlaySync> createState() => _SystemUiOverlaySyncState();
}

class _SystemUiOverlaySyncState extends State<_SystemUiOverlaySync> {
  static const MethodChannel _systemUiChannel = MethodChannel(
    'com.example.game/system_ui',
  );

  @override
  void initState() {
    super.initState();
    unawaited(_initializeSystemUi());
  }

  Future<void> _initializeSystemUi() async {
    try {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    } on MissingPluginException {
      // Non-Android test hosts may not expose the System UI platform channel.
    } on PlatformException catch (error) {
      if (kDebugMode) {
        debugPrint('Could not enable edge-to-edge system UI: $error');
      }
    }
    if (!mounted) return;

    await _applyNativeNavigationBarTheme();
    if (!mounted) return;

    SystemChrome.setSystemUIOverlayStyle(widget.style);
  }

  Future<void> _applyNativeNavigationBarTheme() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;

    try {
      await _systemUiChannel.invokeMethod<void>(
        'applyNavigationBarTheme',
        <String, Object>{'isDark': widget.isDark},
      );
    } on MissingPluginException {
      // Widget tests and non-Android test hosts do not register MainActivity's
      // channel. Android production builds include the handler.
    } on PlatformException catch (error) {
      if (kDebugMode) {
        debugPrint('Could not synchronize Android navigation bar: $error');
      }
    }
  }

  @override
  void didUpdateWidget(covariant _SystemUiOverlaySync oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isDark != widget.isDark) {
      unawaited(_applyNativeNavigationBarTheme());
    }
    if (oldWidget.style != widget.style) {
      SystemChrome.setSystemUIOverlayStyle(widget.style);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: widget.style,
      child: widget.child,
    );
  }
}
