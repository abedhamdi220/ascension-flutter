import 'package:flutter/material.dart' show Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/theme/app_colors.dart';

void main() {
  group('AppColors semantic surface tokens', () {
    test('panel tokens preserve the existing light and dark values', () {
      expect(AppColors.surfacePanelDarkBackground, const Color(0xFF17181B));
      expect(AppColors.surfacePanelDarkBorder, const Color(0xFF2C2D31));
      expect(AppColors.surfacePanelDarkForeground, const Color(0xFFEEEAE2));
      expect(AppColors.surfacePanelLightBackground, const Color(0xFFFBF8F2));
      expect(AppColors.surfacePanelLightBorder, const Color(0xFFDED6CA));
      expect(AppColors.surfacePanelLightForeground, const Color(0xFF2E2922));
    });

    test('text and shadow tokens preserve the existing values', () {
      expect(AppColors.textMutedDark, const Color(0xFF969188));
      expect(AppColors.textMutedLight, const Color(0xFF7F776B));
      expect(AppColors.textPrimaryDark, const Color(0xFFEEEAE2));
      expect(AppColors.textPrimaryLight, const Color(0xFF2E2922));
      expect(AppColors.textAccentLight, const Color(0xFF936D38));
      expect(AppColors.cardShadowDark, const Color(0x33000000));
      expect(AppColors.cardShadowLight, const Color(0x0B40321D));
    });

    test('legacy names remain exact aliases during migration', () {
      expect(
        AppColors.focusPanelDarkBackground,
        AppColors.surfacePanelDarkBackground,
      );
      expect(
        AppColors.focusPanelDarkBorder,
        AppColors.surfacePanelDarkBorder,
      );
      expect(
        AppColors.focusPanelDarkForeground,
        AppColors.surfacePanelDarkForeground,
      );
      expect(
        AppColors.focusPanelLightBackground,
        AppColors.surfacePanelLightBackground,
      );
      expect(
        AppColors.focusPanelLightBorder,
        AppColors.surfacePanelLightBorder,
      );
      expect(
        AppColors.focusPanelLightForeground,
        AppColors.surfacePanelLightForeground,
      );
      expect(AppColors.focusMutedDark, AppColors.textMutedDark);
      expect(AppColors.focusMutedLight, AppColors.textMutedLight);
      expect(
        AppColors.focusSchulteStatDarkForeground,
        AppColors.textPrimaryDark,
      );
      expect(
        AppColors.focusSchulteStatLightForeground,
        AppColors.textPrimaryLight,
      );
      expect(
        AppColors.focusSchulteStatLightAccent,
        AppColors.textAccentLight,
      );
      expect(
        AppColors.focusSchulteStatDarkShadow,
        AppColors.cardShadowDark,
      );
      expect(
        AppColors.focusSchulteStatLightShadow,
        AppColors.cardShadowLight,
      );
    });
  });
}
