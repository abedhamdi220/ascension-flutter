import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/domain/character_curve.dart';
import 'package:life_game/core/enums/chess_piece_enum.dart';
import 'package:life_game/core/services/overlay_queue.dart';
import 'package:life_game/core/services/points_service.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/chess_piece_widget.dart';
import 'package:life_game/features/profile/presentation/controllers/inventory_controller.dart';

/// Unified overlay for level-up and new-piece evolution celebrations,
/// styled to match the V11.4 editorial design system.
/// Displays stage (piece) names only without titles.
abstract final class LevelUpOverlay {
  static Future<void> show(
    BuildContext context,
    PointsAwardResult result,
  ) async {
    if (!result.didLevelUp) return;

    final queue = context.read<OverlayQueue>();
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    var routeActive = false;

    await queue.enqueue<Object?>(
      () async {
        if (!context.mounted) return null;
        routeActive = true;
        await showGeneralDialog<void>(
          context: context,
          useRootNavigator: true,
          barrierDismissible: false,
          barrierLabel: 'Level up',
          barrierColor: AppColors.black.withValues(alpha: 0.88),
          transitionDuration: const Duration(milliseconds: 220),
          pageBuilder: (dialogContext, animation, secondaryAnimation) {
            final inventory = context.read<InventoryController>();
            return _LevelUpDialog(
              result: result,
              skinKey: inventory.selectedSkin,
              onContinue: () {
                if (!routeActive) return;
                routeActive = false;
                Navigator.of(dialogContext, rootNavigator: true).pop();
              },
            );
          },
          transitionBuilder: (context, animation, secondaryAnimation, child) =>
              FadeTransition(opacity: animation, child: child),
        );
        routeActive = false;
        return null;
      },
      onPriorityRequest: () {
        // Eye Break is time-sensitive: close the active Level Up route so the
        // priority overlay can be presented immediately by the shared queue.
        if (!routeActive || !rootNavigator.mounted || !rootNavigator.canPop()) {
          return false;
        }
        routeActive = false;
        rootNavigator.pop();
        return true;
      },
    );
  }
}

class _LevelUpDialog extends StatefulWidget {
  const _LevelUpDialog({
    required this.result,
    required this.onContinue,
    required this.skinKey,
  });

  final PointsAwardResult result;
  final VoidCallback onContinue;
  final String? skinKey;

  @override
  State<_LevelUpDialog> createState() => _LevelUpDialogState();
}

class _LevelUpDialogState extends State<_LevelUpDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _raysOpacity;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _scaleAnim = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOutBack),
    );
    _raysOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOut),
    );
    _entranceController.forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  int? _nextPieceLevel(int currentLevel) {
    const thresholds = [11, 21, 31, 41, 51];
    for (final t in thresholds) {
      if (currentLevel < t) return t;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final result = widget.result;

    // V11.4 Editorial Palette Tokens
    final baseBg = isDark ? AppColors.colorFF101114 : AppColors.lightPageBackgroundStart;
    final cardBg = isDark
        ? AppColors.editorialCardDarkBackground
        : AppColors.editorialCardLightBackground;
    final cardBorder = isDark
        ? AppColors.editorialCardDarkBorder
        : AppColors.editorialCardLightBorder;
    final primaryText = isDark
        ? AppColors.colorFFF0E8DA
        : AppColors.focusSchulteStatLightForeground;
    final mutedText = isDark
        ? AppColors.focusMutedDark
        : AppColors.focusMutedLight;
    final goldText = isDark
        ? AppColors.onboardingLightCycleSelectedBorder
        : AppColors.focusSchulteStatLightAccent;
    final chipOnBg = isDark
        ? AppColors.darkChipSelectedBackground
        : AppColors.lightChipSelectedBackground;
    final chipOnBorder = isDark
        ? AppColors.darkChipSelectedBorder
        : AppColors.lightChipSelectedBorder;
    final chipOnText = isDark
        ? AppColors.darkChipSelectedText
        : AppColors.lightChipSelectedText;
    final chipOffBg = isDark
        ? AppColors.darkChipBackground
        : AppColors.lightChipBackground;
    final chipOffBorder = isDark
        ? AppColors.darkChipBorder
        : AppColors.lightChipBorder;
    final chipOffText = isDark
        ? AppColors.darkChipText
        : AppColors.lightChipText;

    final stageName = _pieceName(strings, result.afterPiece);
    final nextMilestoneLevel = _nextPieceLevel(result.afterLevel);

    // Filter out title unlocks so only appearance/non-title unlocks are shown.
    final visibleUnlocks = result.unlockedItems
        .where((item) => !item.labelKey.startsWith('unlockTitle'))
        .toList(growable: false);

    final xpText = result.afterLevel >= EconomyConfig.maxCharacterLevel
        ? strings.levelUpXpMax(
            NumberFormat.decimalPattern('en').format(result.afterXp),
          )
        : strings.levelUpXpProgress(
            NumberFormat.decimalPattern('en').format(result.afterXp),
            NumberFormat.decimalPattern('en').format(
              CharacterCurve.pointsInLevel(result.afterXp),
            ),
            NumberFormat.decimalPattern('en').format(
              EconomyConfig.xpPerCharacterLevel,
            ),
          );

    return PopScope<void>(
      canPop: false,
      child: Scaffold(
        backgroundColor: baseBg,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // V11.4 'k1' atmospheric chess backdrop
            Opacity(
              opacity: isDark ? 0.34 : 0.14,
              child: Image.asset(
                AppAssets.coverSplash,
                fit: BoxFit.cover,
                alignment: const Alignment(0.38, 0.0),
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isDark
                      ? [
                          AppColors.colorFF101114.withValues(alpha: 0.72),
                          AppColors.colorFF101114.withValues(alpha: 0.56),
                          AppColors.colorFF0B0C0E.withValues(alpha: 0.94),
                        ]
                      : [
                          AppColors.lightPageBackgroundStart.withValues(alpha: 0.86),
                          AppColors.lightPageBackgroundStart.withValues(alpha: 0.76),
                          AppColors.lightPageBackgroundStart.withValues(alpha: 0.96),
                        ],
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, viewport) {
                  final oldPieceSize = (viewport.maxWidth * 0.27)
                      .clamp(84.0, 100.0)
                      .toDouble();
                  final newPieceSize = result.didChangePiece
                      ? (viewport.maxWidth * 0.35).clamp(112.0, 132.0).toDouble()
                      : (viewport.maxWidth * 0.40).clamp(124.0, 152.0).toDouble();
                  final contentMinHeight = math
                      .max(
                        0.0,
                        viewport.maxHeight -
                            AppSizes.buttonHeight -
                            AppSizes.s32 -
                            AppSizes.s24,
                      )
                      .toDouble();

                  Widget heroSection = _buildHeroSection(
                    context: context,
                    strings: strings,
                    result: result,
                    stageName: stageName,
                    oldPieceSize: oldPieceSize,
                    newPieceSize: newPieceSize,
                    isDark: isDark,
                    primaryText: primaryText,
                    mutedText: mutedText,
                    goldText: goldText,
                    chipOnBg: chipOnBg,
                    chipOnBorder: chipOnBorder,
                    chipOnText: chipOnText,
                  );

                  if (!reduceMotion) {
                    heroSection = AnimatedBuilder(
                      animation: _entranceController,
                      builder: (context, child) => Transform.scale(
                        scale: _scaleAnim.value,
                        child: child,
                      ),
                      child: heroSection,
                    );
                  }

                  return Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(
                            AppSizes.s16,
                            AppSizes.s16,
                            AppSizes.s16,
                            AppSizes.s12,
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: contentMinHeight,
                            ),
                            child: AppContentWidth(
                              maxWidth: 440,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // Sunburst conic rays (.lu::before) + piece hero
                                  Stack(
                                    alignment: Alignment.center,
                                    clipBehavior: Clip.none,
                                    children: [
                                      Positioned(
                                        top: -40,
                                        child: IgnorePointer(
                                          child: AnimatedBuilder(
                                            animation: _raysOpacity,
                                            builder: (context, _) => Opacity(
                                              opacity: reduceMotion
                                                  ? 1.0
                                                  : _raysOpacity.value,
                                              child: CustomPaint(
                                                size: const Size(340, 340),
                                                painter: _ConicRaysPainter(
                                                  color: AppColors.skillTreeRingDarkColor
                                                      .withValues(
                                                        alpha: isDark
                                                            ? 0.20
                                                            : 0.24,
                                                      ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      heroSection,
                                    ],
                                  ),
                                  SizedBox(height: AppSizes.scale(20)),
                                  // Editorial summary / unlock card (.cd)
                                  if (result.didChangePiece &&
                                      visibleUnlocks.isNotEmpty)
                                    AppCard(
                                      flat: true,
                                      backgroundColor: cardBg,
                                      borderColor: cardBorder,
                                      radius: AppSizes.scale(16),
                                      padding: EdgeInsets.all(AppSizes.s16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            strings.levelUpUnlocked,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(color: mutedText),
                                          ),
                                          AppSizes.gapH8,
                                          Wrap(
                                            spacing: AppSizes.s8,
                                            runSpacing: AppSizes.s8,
                                            children: [
                                              for (
                                                var i = 0;
                                                i < visibleUnlocks.length;
                                                i++
                                              )
                                                _EditorialChip(
                                                  label: _unlockLabel(
                                                    strings,
                                                    visibleUnlocks[i].labelKey,
                                                  ),
                                                  backgroundColor: i == 0
                                                      ? chipOnBg
                                                      : chipOffBg,
                                                  borderColor: i == 0
                                                      ? chipOnBorder
                                                      : chipOffBorder,
                                                  textColor: i == 0
                                                      ? chipOnText
                                                      : chipOffText,
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    )
                                  else
                                    AppCard(
                                      flat: true,
                                      backgroundColor: cardBg,
                                      borderColor: cardBorder,
                                      radius: AppSizes.scale(16),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: AppSizes.s16,
                                        vertical: AppSizes.s14,
                                      ),
                                      child: Column(
                                        children: [
                                          Text(
                                            stageName,
                                            textAlign: TextAlign.center,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium
                                                ?.copyWith(
                                                  color: goldText,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: AppSizes.font(
                                                    17,
                                                    min: 15,
                                                    max: 19,
                                                  ),
                                                ),
                                          ),
                                          AppSizes.gapH4,
                                          Text(
                                            nextMilestoneLevel != null
                                                ? 'Next appearance unlocks at Level $nextMilestoneLevel.'
                                                : xpText,
                                            textAlign: TextAlign.center,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(color: mutedText),
                                          ),
                                        ],
                                      ),
                                    ),
                                  AppSizes.gapH12,
                                  Text(
                                    xpText,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(color: mutedText),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Full-width gold gradient CTA button (.btn)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          AppSizes.s16,
                          AppSizes.s8,
                          AppSizes.s16,
                          AppSizes.s16,
                        ),
                        child: AppContentWidth(
                          maxWidth: 440,
                          child: _EditorialPrimaryButton(
                            label: strings.continueLabel,
                            isDark: isDark,
                            onPressed: widget.onContinue,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroSection({
    required BuildContext context,
    required AppStrings strings,
    required PointsAwardResult result,
    required String stageName,
    required double oldPieceSize,
    required double newPieceSize,
    required bool isDark,
    required Color primaryText,
    required Color mutedText,
    required Color goldText,
    required Color chipOnBg,
    required Color chipOnBorder,
    required Color chipOnText,
  }) {
    if (result.didChangePiece) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ChessPieceWidget(
            piece: result.beforePiece,
            bandFill: 1,
            skinKey: widget.skinKey,
            semanticLabel: _pieceName(strings, result.beforePiece),
            size: oldPieceSize,
          ),
          Padding(
            padding: EdgeInsets.symmetric(vertical: AppSizes.scale(2)),
            child: Text(
              '↓',
              style: TextStyle(
                fontSize: AppSizes.scale(26),
                color: goldText,
                height: 1.0,
              ),
            ),
          ),
          _GlowingPiece(
            size: newPieceSize,
            isDark: isDark,
            child: ChessPieceWidget(
              piece: result.afterPiece,
              bandFill: 0,
              skinKey: widget.skinKey,
              semanticLabel: stageName,
              size: newPieceSize,
            ),
          ),
          AppSizes.gapH10,
          _EditorialChip(
            label: strings.levelUpNewPiece,
            backgroundColor: chipOnBg,
            borderColor: chipOnBorder,
            textColor: chipOnText,
          ),
          AppSizes.gapH8,
          Text(
            stageName,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontFamily: AppFontFamilies.brand,
              fontWeight: FontWeight.w700,
              fontSize: AppSizes.font(26, min: 22, max: 30),
              color: primaryText,
            ),
          ),
          AppSizes.gapH4,
          Text(
            strings.levelUpAt(result.afterLevel),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: mutedText,
            ),
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _GlowingPiece(
          size: newPieceSize,
          isDark: isDark,
          child: ChessPieceWidget(
            piece: result.afterPiece,
            bandFill: CharacterCurve.bandFill(result.afterXp),
            skinKey: widget.skinKey,
            semanticLabel: stageName,
            size: newPieceSize,
          ),
        ),
        AppSizes.gapH12,
        _EditorialChip(
          label: strings.levelUpTitle,
          backgroundColor: chipOnBg,
          borderColor: chipOnBorder,
          textColor: chipOnText,
        ),
        AppSizes.gapH8,
        Text(
          strings.levelUpAt(result.afterLevel),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontFamily: AppFontFamilies.brand,
            fontWeight: FontWeight.w700,
            fontSize: AppSizes.font(28, min: 24, max: 32),
            color: primaryText,
          ),
        ),
        AppSizes.gapH4,
        Text(
          stageName,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: goldText,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  static String _pieceName(AppStrings strings, ChessPieceEnum piece) =>
      switch (piece) {
        ChessPieceEnum.pawn => strings.piecePawn,
        ChessPieceEnum.knight => strings.pieceKnight,
        ChessPieceEnum.bishop => strings.pieceBishop,
        ChessPieceEnum.rook => strings.pieceRook,
        ChessPieceEnum.queen => strings.pieceQueen,
        ChessPieceEnum.king => strings.pieceKing,
      };

  static String _unlockLabel(AppStrings strings, String key) => switch (key) {
    'unlockAppearancePlatinum' => strings.unlockAppearancePlatinum,
    'unlockTitleRisingKnight' => strings.unlockTitleRisingKnight,
    'unlockAppearanceEbony' => strings.unlockAppearanceEbony,
    'unlockTitleStrategist' => strings.unlockTitleStrategist,
    'unlockAppearanceRoyal' => strings.unlockAppearanceRoyal,
    'unlockTitleFortress' => strings.unlockTitleFortress,
    'unlockTitleSovereign' => strings.unlockTitleSovereign,
    'unlockTitleGrandmaster' => strings.unlockTitleGrandmaster,
    _ => key,
  };
}

class _GlowingPiece extends StatelessWidget {
  const _GlowingPiece({
    required this.size,
    required this.isDark,
    required this.child,
  });

  final double size;
  final bool isDark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            AppColors.professionOverviewHeroEyebrow.withValues(alpha: isDark ? 0.16 : 0.18),
            Colors.transparent,
          ],
          stops: const [0.0, 0.72],
        ),
      ),
      child: Center(child: child),
    );
  }
}

class _EditorialChip extends StatelessWidget {
  const _EditorialChip({
    required this.label,
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
  });

  final String label;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.scale(14),
        vertical: AppSizes.scale(5),
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: AppSizes.font(11, min: 10, max: 12),
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _EditorialPrimaryButton extends StatelessWidget {
  const _EditorialPrimaryButton({
    required this.label,
    required this.isDark,
    required this.onPressed,
  });

  final String label;
  final bool isDark;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final gradientColors = isDark
        ? const [AppColors.skillDetailActionDarkStart, AppColors.skillDetailActionDarkEnd]
        : const [AppColors.colorFFE2C27D, AppColors.colorFFB98741];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppSizes.scale(14)),
        child: Ink(
          width: double.infinity,
          padding: EdgeInsets.symmetric(vertical: AppSizes.scale(14)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.scale(14)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradientColors,
            ),
            border: Border.all(
              color: isDark
                  ? AppColors.skillDetailActionDarkBorder.withValues(alpha: 0.55)
                  : AppColors.colorFFC39B5C,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.onboardingLightCycleSelectedBorder.withValues(alpha: 0.22),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.skillDetailActionDarkText,
              fontSize: AppSizes.font(15, min: 14, max: 16),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }
}

/// Renders the V11.4 `.lu::before` repeating conic sunburst rays
/// masked by a radial gradient fading softly from center to edge.
class _ConicRaysPainter extends CustomPainter {
  const _ConicRaysPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.42);
    final radius = size.width * 0.5;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final shader = RadialGradient(
      center: Alignment.center,
      radius: 0.95,
      colors: [
        color,
        color.withValues(alpha: color.a * 0.55),
        Colors.transparent,
      ],
      stops: const [0.0, 0.36, 1.0],
    ).createShader(rect);

    final paint = Paint()
      ..shader = shader
      ..style = PaintingStyle.fill;

    // 24 rays of 5° each spaced every 15° (matching CSS 5deg / 15deg)
    const rayCount = 24;
    const stepRad = (15 * math.pi) / 180;
    const sweepRad = (5 * math.pi) / 180;

    for (var i = 0; i < rayCount; i++) {
      canvas.drawArc(rect, i * stepRad, sweepRad, true, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ConicRaysPainter oldDelegate) =>
      oldDelegate.color != color;
}
