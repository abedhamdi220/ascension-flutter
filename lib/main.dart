import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:life_game/app/bootstrap/app_bootstrap.dart';
import 'package:life_game/app/bootstrap/app_dependencies.dart';
import 'package:life_game/app/life_game_app.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/splash/presentation/screens/splash_screen.dart';
import 'package:life_game/app/bootstrap/startup_failure_screen.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _BootstrapRoot());
}

class _BootstrapRoot extends StatefulWidget {
  const _BootstrapRoot();

  @override
  State<_BootstrapRoot> createState() => _BootstrapRootState();
}

class _BootstrapRootState extends State<_BootstrapRoot> {
  AppDependencies? _dependencies;
  Object? _startupError;
  bool _isInitializing = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_initialize());
    });
  }

  Future<void> _initialize({bool notifyOnStart = false}) async {
    if (_isInitializing || !mounted) return;
    _isInitializing = true;
    if (notifyOnStart) setState(() {});

    final minimumSplashDuration = Future<void>.delayed(
      SplashScreen.minimumDisplayDuration,
    );

    AppDependencies? initializedDependencies;
    Object? initializationError;
    try {
      initializedDependencies = await AppBootstrap.initialize();
    } catch (error) {
      initializationError = error;
    }

    await minimumSplashDuration;
    if (!mounted) {
      initializedDependencies?.themeController.dispose();
      return;
    }

    setState(() {
      _dependencies = initializedDependencies;
      _startupError = initializationError;
      _isInitializing = false;
    });
  }

  void _retryInitialization() {
    if (_isInitializing) return;
    unawaited(_initialize(notifyOnStart: true));
  }

  @override
  void dispose() {
    _dependencies?.themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dependencies = _dependencies;
    if (dependencies != null) {
      return LifeGameApp(
        dependencies: dependencies,
        splashAlreadyDisplayed: true,
      );
    }

    return ScreenUtilInit(
      designSize: const Size(Constants.designWidth, Constants.designHeight),
      minTextAdapt: true,
      builder: (context, child) => MaterialApp(
        title: Constants.appName,
        debugShowCheckedModeBanner: false,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en')],
        theme: AppTheme.dark,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        home: _startupError == null
            ? const SplashScreen()
            : StartupFailureScreen(
                error: _startupError!,
                isRetrying: _isInitializing,
                onRetry: _retryInitialization,
              ),
      ),
    );
  }
}

