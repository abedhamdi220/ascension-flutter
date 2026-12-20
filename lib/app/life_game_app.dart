import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:life_game/app/app_entry.dart';
import 'package:life_game/app/app_entry_policy.dart';
import 'package:life_game/app/bootstrap/app_dependencies.dart';
import 'package:life_game/app/di/app_providers.dart';
import 'package:life_game/core/constants/constants.dart';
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
        final themeMode = dependencies.themeController.isDarkMode
            ? ThemeMode.dark
            : ThemeMode.light;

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
              builder: (context, navigator) => AppProviders(
                dependencies: dependencies,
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
