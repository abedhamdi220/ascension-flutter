import 'package:life_game/core/domain/age_calculator.dart';
import 'package:life_game/core/models/profile_model.dart';


enum AppEntryDestination { splash, onboarding, main }

abstract final class AppEntryPolicy {
  static bool hasUsableProfile(ProfileModel? profile, DateTime today) {
    if (profile == null || profile.name.trim().isEmpty) return false;
    final birthDate = AgeCalculator.tryFromDayKey(profile.birthDay);
    return birthDate != null &&
        AgeCalculator.tryAgeOn(birthDate, today) != null;
  }

  static AppEntryDestination destination({
    required bool skipSplash,
    required bool onboardingComplete,
    required bool hasProfile,
  }) {
    if (!skipSplash) return AppEntryDestination.splash;
    return canEnterMain(
          onboardingComplete: onboardingComplete,
          hasProfile: hasProfile,
        )
        ? AppEntryDestination.main
        : AppEntryDestination.onboarding;
  }

  static bool canEnterMain({
    required bool onboardingComplete,
    required bool hasProfile,
  }) => onboardingComplete && hasProfile;

  static bool shouldReplay({
    required bool onboardingComplete,
    required bool hasProfile,
  }) => !onboardingComplete && hasProfile;
}

abstract final class OnboardingPolicy {
  static bool canSkipPage(int pageIndex) => pageIndex == 0;

  static int skipDestination(int pageIndex) =>
      canSkipPage(pageIndex) ? pageIndex + 1 : pageIndex;
}
