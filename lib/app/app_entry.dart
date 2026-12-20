import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:life_game/app/app_entry_policy.dart';
import 'package:life_game/app/navigation/main_shell.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/features/onboarding/presentation/controllers/profile_controller.dart';
import 'package:life_game/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:life_game/features/splash/presentation/screens/splash_screen.dart';

class AppEntry extends StatefulWidget {
  const AppEntry({
    this.skipSplash = false,
    this.initialOnboardingComplete = false,
    this.initialHasProfile = false,
    super.key,
  });

  final bool skipSplash;
  final bool initialOnboardingComplete;
  final bool initialHasProfile;

  @override
  State<AppEntry> createState() => _AppEntryState();
}

class _AppEntryState extends State<AppEntry> {
  late AppEntryDestination _stage;
  bool _isReplay = false;

  @override
  void initState() {
    super.initState();
    _stage = AppEntryPolicy.destination(
      skipSplash: widget.skipSplash,
      onboardingComplete: widget.initialOnboardingComplete,
      hasProfile: widget.initialHasProfile,
    );
    _isReplay = AppEntryPolicy.shouldReplay(
      onboardingComplete: widget.initialOnboardingComplete,
      hasProfile: widget.initialHasProfile,
    );
  }

  void _handleSplashReady() {
    if (!mounted) return;

    final hasProfile = AppEntryPolicy.hasUsableProfile(
      context.read<ProfileController>().profile,
      context.read<GuardedClock>().now(),
    );
    final onboardingComplete = context
        .read<PreferencesManager>()
        .onboardingComplete;

    setState(() {
      _stage =
          AppEntryPolicy.canEnterMain(
            onboardingComplete: onboardingComplete,
            hasProfile: hasProfile,
          )
          ? AppEntryDestination.main
          : AppEntryDestination.onboarding;
      _isReplay = AppEntryPolicy.shouldReplay(
        onboardingComplete: onboardingComplete,
        hasProfile: hasProfile,
      );
    });
  }

  void _enterMain() {
    if (!mounted) return;


    final hasProfile = AppEntryPolicy.hasUsableProfile(
      context.read<ProfileController>().profile,
      context.read<GuardedClock>().now(),
    );
    final onboardingComplete = context
        .read<PreferencesManager>()
        .onboardingComplete;

    setState(() {
      if (AppEntryPolicy.canEnterMain(
        onboardingComplete: onboardingComplete,
        hasProfile: hasProfile,
      )) {
        _stage = AppEntryDestination.main;
        _isReplay = false;
      } else {
        _stage = AppEntryDestination.onboarding;
        _isReplay = AppEntryPolicy.shouldReplay(
          onboardingComplete: onboardingComplete,
          hasProfile: hasProfile,
        );
      }
    });
  }

  Future<void> _replayOnboarding() async {
    await context.read<PreferencesManager>().setOnboardingComplete(false);
    if (!mounted) return;

    final hasProfile = AppEntryPolicy.hasUsableProfile(
      context.read<ProfileController>().profile,
      context.read<GuardedClock>().now(),
    );
    setState(() {
      _isReplay = hasProfile;
      _stage = AppEntryDestination.onboarding;
    });
  }

  @override
  Widget build(BuildContext context) {
    return switch (_stage) {
      AppEntryDestination.splash => SplashScreen(onReady: _handleSplashReady),
      AppEntryDestination.onboarding => OnboardingScreen(
        isReplay: _isReplay,
        onCompleted: _enterMain,
      ),
      AppEntryDestination.main => MainShell(
        onReplayOnboarding: _replayOnboarding,
      ),
    };
  }
}
