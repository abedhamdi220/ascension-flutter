import 'package:life_game/core/constants/app_sizes.dart';


abstract final class AppFontSizes {
  static double get wordmark => AppSizes.font(40, min: 36, max: 46);
  static double get headline => AppSizes.font(24, min: 22, max: 28);
  static double get professionPickerHeadline =>
      AppSizes.font(22, min: 20, max: 25);
  static double get sessionTimer => AppSizes.font(44, min: 40, max: 48);
  static double get businessAmount => AppSizes.font(34, min: 30, max: 39);
  static double get businessMetricValue => AppSizes.font(20, min: 18, max: 23);
  static double get businessMetricLabel => AppSizes.font(11, min: 10, max: 12);
  static double get businessLevelLabel => AppSizes.font(9, min: 9, max: 10.5);
  static double get onboardingTitle => AppSizes.font(26, min: 22, max: 30);
  static double get title => AppSizes.font(20, min: 18, max: 23);
  static double get section => AppSizes.font(16, min: 15, max: 18);
  static double get bodyLarge => AppSizes.font(15, min: 14, max: 17);
  static double get body => AppSizes.font(14, min: 13, max: 16);
  static double get label => AppSizes.font(13, min: 12, max: 15);
  static double get caption => AppSizes.font(12, min: 11, max: 14);
  static double get micro => AppSizes.font(11, min: 10, max: 12);
  static double get button => AppSizes.font(15, min: 14, max: 17);
}
