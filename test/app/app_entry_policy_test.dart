import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/app/app_entry_policy.dart';
import 'package:life_game/core/models/profile_model.dart';

void main() {
  group('AppEntryPolicy', () {
    test(
      'rejects an unusable profile and allows repairing it in onboarding',
      () {
        final today = DateTime(2026, 12, 12);
        const emptyName = ProfileModel(
          name: '   ',
          birthDay: '2000-01-01',
          createdAt: 1,
        );
        const malformedBirthDate = ProfileModel(
          name: 'Player',
          birthDay: '2000-02-30',
          createdAt: 1,
        );
        const futureBirthDate = ProfileModel(
          name: 'Player',
          birthDay: '2027-01-01',
          createdAt: 1,
        );

        expect(AppEntryPolicy.hasUsableProfile(emptyName, today), isFalse);
        expect(
          AppEntryPolicy.hasUsableProfile(malformedBirthDate, today),
          isFalse,
        );
        expect(
          AppEntryPolicy.hasUsableProfile(futureBirthDate, today),
          isFalse,
        );
        expect(
          AppEntryPolicy.destination(
            skipSplash: true,
            onboardingComplete: true,
            hasProfile: false,
          ),
          AppEntryDestination.onboarding,
        );
        expect(
          AppEntryPolicy.shouldReplay(
            onboardingComplete: false,
            hasProfile: false,
          ),
          isFalse,
        );
      },
    );

    test('accepts a valid saved profile', () {
      const profile = ProfileModel(
        name: 'Player',
        birthDay: '2002-03-12',
        createdAt: 1,
      );

      expect(
        AppEntryPolicy.hasUsableProfile(profile, DateTime(2026, 12, 12)),
        isTrue,
      );
    });

    test('shows splash when the branded splash has not been displayed', () {
      expect(
        AppEntryPolicy.destination(
          skipSplash: false,
          onboardingComplete: true,
          hasProfile: true,
        ),
        AppEntryDestination.splash,
      );
    });

    test('enters main only when onboarding and profile are both complete', () {
      expect(
        AppEntryPolicy.destination(
          skipSplash: true,
          onboardingComplete: true,
          hasProfile: true,
        ),
        AppEntryDestination.main,
      );
    });

    test('returns to editable onboarding when profile is missing', () {
      expect(
        AppEntryPolicy.destination(
          skipSplash: true,
          onboardingComplete: true,
          hasProfile: false,
        ),
        AppEntryDestination.onboarding,
      );
      expect(
        AppEntryPolicy.shouldReplay(
          onboardingComplete: false,
          hasProfile: false,
        ),
        isFalse,
      );
      expect(
        AppEntryPolicy.shouldReplay(
          onboardingComplete: true,
          hasProfile: false,
        ),
        isFalse,
      );
    });

    test(
      'uses read-only replay when profile exists but onboarding is incomplete',
      () {
        expect(
          AppEntryPolicy.destination(
            skipSplash: true,
            onboardingComplete: false,
            hasProfile: true,
          ),
          AppEntryDestination.onboarding,
        );
        expect(
          AppEntryPolicy.shouldReplay(
            onboardingComplete: false,
            hasProfile: true,
          ),
          isTrue,
        );
      },
    );

    test('uses editable onboarding on a clean first launch', () {
      expect(
        AppEntryPolicy.destination(
          skipSplash: true,
          onboardingComplete: false,
          hasProfile: false,
        ),
        AppEntryDestination.onboarding,
      );
      expect(
        AppEntryPolicy.shouldReplay(
          onboardingComplete: false,
          hasProfile: false,
        ),
        isFalse,
      );
    });
  });

  group('OnboardingPolicy', () {
    test('allows skipping the idea page only', () {
      expect(OnboardingPolicy.canSkipPage(0), isTrue);
      expect(OnboardingPolicy.skipDestination(0), 1);
      expect(OnboardingPolicy.canSkipPage(1), isFalse);
      expect(OnboardingPolicy.skipDestination(1), 1);
      expect(OnboardingPolicy.canSkipPage(2), isFalse);
      expect(OnboardingPolicy.skipDestination(2), 2);
    });
  });
}
