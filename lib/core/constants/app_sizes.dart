import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:life_game/core/constants/constants.dart';


abstract final class AppSizes {

  static const double minimumInteractiveDimension = 48;

  static const double _minScale = 0.85;
  static const double _maxScale = 1.15;

  static double get scaleFactor {
    final screen = ScreenUtil();
    final width = screen.screenWidth;
    final height = screen.screenHeight;
    if (width <= 0 || height <= 0) return 1;

    final shortestScreenSide = math.min(width, height);
    final shortestDesignSide = math.min(
      Constants.designWidth,
      Constants.designHeight,
    );
    return (shortestScreenSide / shortestDesignSide)
        .clamp(_minScale, _maxScale)
        .toDouble();
  }

  static double scale(double value) => value * scaleFactor;


  static double font(
    double value, {
    required double min,
    required double max,
  }) => scale(value).clamp(min, max).toDouble();

  static double _viewportHeight(double designHeight, {required double min}) {
    final scaledByDesign = scale(designHeight);
    final scaledByViewport = designHeight.h;
    return math.min(scaledByDesign, math.max(min, scaledByViewport)).toDouble();
  }


  static double get s4 => scale(4);
  static double get s6 => scale(6);
  static double get s8 => scale(8);
  static double get s10 => scale(10);
  static double get s12 => scale(12);
  static double get s14 => scale(14);
  static double get s16 => scale(16);
  static double get s20 => scale(20);
  static double get s24 => scale(24);
  static double get s28 => scale(28);

  static double get s32 => scale(32);
  static double get s36 => scale(36);

  static double get s40 => scale(40);
  static double get s48 => scale(48);
  static double get s56 => scale(56);
  static double get s80 => scale(80);
  static double get s160 => scale(160);
  static double get s240 => scale(240);

  // ── Ready-made gaps ────────────────────────────────────────────
  static SizedBox get gapH4 => SizedBox(height: s4);
  static SizedBox get gapH6 => SizedBox(height: s6);
  static SizedBox get gapH8 => SizedBox(height: s8);
  static SizedBox get gapH10 => SizedBox(height: s10);
  static SizedBox get gapH12 => SizedBox(height: s12);
  static SizedBox get gapH16 => SizedBox(height: s16);
  static SizedBox get gapH24 => SizedBox(height: s24);
  static SizedBox get gapH28 => SizedBox(height: s28);
  static SizedBox get gapH32 => SizedBox(height: s32);
  static SizedBox get gapW4 => SizedBox(width: s4);
  static SizedBox get gapW6 => SizedBox(width: s6);
  static SizedBox get gapW8 => SizedBox(width: s8);
  static SizedBox get gapW10 => SizedBox(width: s10);
  static SizedBox get gapW12 => SizedBox(width: s12);
  static SizedBox get gapW16 => SizedBox(width: s16);

  // ── Padding ────────────────────────────────────────────────────
  static EdgeInsets get screenPadding => EdgeInsets.symmetric(horizontal: s16);
  static EdgeInsets get cardPadding => EdgeInsets.all(s16);

  // ── Radii ──────────────────────────────────────────────────────
  static double get radiusBar => scale(4);
  static double get radiusInput => scale(12);
  static double get radiusButton => scale(12);
  static double get radiusCard => scale(16);
  static double get radiusSheet => scale(24);
  static const double radiusPill = 999;

  // ── Heights and borders ───────────────────────────────────────
  static double get buttonHeight =>
      math.max(minimumInteractiveDimension, scale(48)).toDouble();
  static double get compactButtonHeight => math.max(44, scale(44)).toDouble();
  static double get onboardingPieceSize => scale(90);
  static double get progressBarHeight => scale(6);
  static double get zoneBarHeight => scale(10);
  static double get bottomNavHeight =>
      math.max(minimumInteractiveDimension, scale(48)).toDouble();
  static double get appBarHeight => math.max(48, scale(48)).toDouble();
  static const double borderWidth = 1;
  static const double borderWidthStrong = 2;

  // ── Icons ──────────────────────────────────────────────────────
  static double get iconS => scale(16);
  static double get iconM => scale(24);
  static double get iconL => scale(32);
  static double get iconXL => scale(48);

  // ── Rings ──────────────────────────────────────────────────────
  static double get ringSizeS => scale(56);
  static double get ringSizeM => scale(80);
  static double get ringStroke => scale(10);
  static double get foundationSkillRingSize => scale(88);
  static double get foundationSkillRingStroke => scale(6);
  static double get foundationPieceSize => scale(13);
  static double get professionOverviewRingSize => scale(92);
  static double get professionSkillRingSize => scale(54);
  static double get professionSkillRingStroke => scale(4);
  static double get professionSkillTileWidth => scale(62);
  static double get developmentIconSize => scale(18);
  static double get microFontSize => font(9, min: 9, max: 10);

  // ── Character and home ─────────────────────────────────────────
  static double get characterPieceSize => scale(100);
  static double get characterPlinthWidth => scale(170);
  static double get characterPlinthHeight => _viewportHeight(40, min: 32);
  static double get characterPlinthOverlap => scale(22);
  static double get characterPlinthBottomGap => scale(6);
  static double get levelUpPieceSize => scale(88);
  static double get levelUpCharacterSize => scale(115);
  static double get sessionRingSize => scale(210);
  static double get skillPageRingSize => scale(84);
  static double get skillPageRingStroke => scale(5);
  static double get skillTreeSummaryRingSize => scale(72);
  static double get skillTreeNodeRingSize => scale(44);
  static double get skillTreeNodeRingStroke => scale(3);
  static double get developmentRingSize => scale(76);
  static double get developmentRingStroke => scale(4);
  static double get developmentItemGap => scale(6);
  static double get homeSectionGap => scale(12);
  static double get homeAppBarHeight => appBarHeight;
  static double get homeFocusButtonHeight => math.max(32, scale(30)).toDouble();
  static double get homeCoverHeight => _viewportHeight(250, min: 120);
  static double get featureCoverHeight => _viewportHeight(136, min: 80);
  static double get homeCardCompactPadding => scale(12);
  static double get denseCardPadding => scale(10);

  static double get bottomNavigationIconSize => scale(20);


  static double bottomNavigationIconSizeForWidth(double viewportWidth) =>
      scale(viewportWidth <= 420 ? 17 : 20);

  static double bottomNavigationLabelSizeForWidth(double viewportWidth) =>
      viewportWidth <= 420
      ? font(7.5, min: 7.5, max: 8)
      : microFontSize;

  static double bottomNavigationGapForWidth(double viewportWidth) =>
      scale(viewportWidth <= 420 ? 1 : 2);

  static EdgeInsets bottomNavigationPaddingForWidth(double viewportWidth) =>
      viewportWidth <= 420
      ? EdgeInsets.fromLTRB(scale(8), scale(8), scale(8), scale(13))
      : EdgeInsets.fromLTRB(scale(7), scale(9), scale(7), scale(15));

  static double bottomNavigationHeightForWidth(double viewportWidth) =>
      viewportWidth <= 420
      ? bottomNavHeight
      : math.max(52, scale(56)).toDouble();
}
