import 'dart:math' as math;

import 'package:intl/intl.dart' as intl;
import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/enums/chess_piece_enum.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/widgets/app_progress_bar.dart';
import 'package:life_game/core/widgets/chess_piece_widget.dart';

class CharacterStatus extends StatelessWidget {
  const CharacterStatus({
    required this.name,
    required this.age,
    required this.level,
    required this.piece,
    required this.pieceName,
    required this.titleName,
    required this.totalXp,
    required this.currentLevelXp,
    required this.levelProgress,
    required this.bandFill,
    required this.skinKey,
    required this.numberFormat,
    super.key,
  });

  final String name;
  final int? age;
  final int level;
  final ChessPieceEnum piece;
  final String pieceName;
  final String titleName;
  final int totalXp;
  final int currentLevelXp;
  final double levelProgress;
  final double bandFill;
  final String? skinKey;
  final intl.NumberFormat numberFormat;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 360.0;
        final pieceColumnWidth = math.min(
          AppSizes.scale(104),
          availableWidth * 0.34,
        );
        final pieceAreaHeight = AppSizes.scale(118);
        final currentXpLabel = level >= EconomyConfig.maxCharacterLevel
            ? strings.homeMaxLevel
            : '${numberFormat.format(currentLevelXp)} / '
                  '${numberFormat.format(EconomyConfig.xpPerCharacterLevel)}';
        final isLight = Theme.of(context).brightness == Brightness.light;
        final heroPadding = AppSizes.scale(14);
        final pieceGap = AppSizes.scale(9);

        return Container(
          constraints: BoxConstraints(minHeight: AppSizes.scale(154)),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.scale(18)),
            gradient: LinearGradient(
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
              stops: isLight ? const [0, 0.65, 1] : const [0, 0.6, 1],
              colors: isLight
                  ? const [
                      AppColors.homeHeroLightStart,
                      AppColors.homeHeroLightMiddle,
                      AppColors.homeHeroLightEnd,
                    ]
                  : const [
                      AppColors.homeHeroDarkStart,
                      AppColors.homeHeroDarkMiddle,
                      AppColors.homeHeroDarkEnd,
                    ],
            ),
            border: Border.all(
              color: isLight
                  ? AppColors.homeHeroLightBorder
                  : AppColors.homeHeroDarkBorder,
              width: AppSizes.borderWidth,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isLight ? 0.22 : 0.34),
                blurRadius: AppSizes.s24,
                offset: Offset(0, AppSizes.s10),
              ),
            ],
          ),
          // This English Home card keeps its original LTR composition: copy
          // on the left and the chess-piece focal point on the right.
          // The chessboard is a decorative surface. All character data and the
          // piece itself remain live Flutter widgets above this background.
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              Positioned.fill(
                child: Image.asset(
                  AppAssets.artworkHomeChessboardBackground,
                  cacheWidth: math
                      .min(
                        (availableWidth *
                                MediaQuery.devicePixelRatioOf(context))
                            .ceil(),
                        1600,
                      )
                      .toInt(),
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  filterQuality: FilterQuality.high,
                  excludeFromSemantics: true,
                  errorBuilder: (context, error, stackTrace) =>
                      const SizedBox.expand(),
                ),
              ),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      stops: [0, 0.42, 0.72, 1],
                      colors: [
                        AppColors.color50070A0D,
                        AppColors.color30070A0D,
                        AppColors.color16070A0D,
                        AppColors.color08070A0D,
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(heroPadding),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            constraints: BoxConstraints(
                              maxWidth:
                                  availableWidth -
                                  (heroPadding * 2) -
                                  pieceColumnWidth -
                                  pieceGap,
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: AppSizes.s8,
                              vertical: AppSizes.s4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.homeHeroPillBackground,
                              borderRadius: BorderRadius.circular(
                                AppSizes.radiusPill,
                              ),
                              border: Border.all(
                                color: AppColors.homeHeroPillBorder,
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'LEVEL $level · ${pieceName.toUpperCase()}',
                                maxLines: 1,
                                textDirection: TextDirection.ltr,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      color: AppColors.homeHeroPillText,
                                      fontWeight: FontWeight.w800,
                                      fontSize: AppSizes.font(
                                        8,
                                        min: 8,
                                        max: 9,
                                      ),
                                      letterSpacing: 1.1,
                                    ),
                              ),
                            ),
                          ),
                          SizedBox(height: AppSizes.s6),
                          Text(
                            pieceName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  fontFamily: AppFontFamilies.brand,
                                  fontSize: AppSizes.font(21, min: 18, max: 23),
                                  height: 1.12,
                                  color: AppColors.homeHeroTitle,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          SizedBox(height: AppSizes.s4),
                          Text(
                            age == null
                                ? name
                                : '$name · ${strings.homeAgeLine(age!)}',
                            softWrap: true,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: AppColors.homeHeroName,
                                  fontSize: AppSizes.font(10, min: 10, max: 11),
                                  height: 1.3,
                                ),
                          ),
                          SizedBox(height: AppSizes.s10),
                          Row(
                            textDirection: TextDirection.ltr,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  '${numberFormat.format(totalXp)} XP',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textDirection: TextDirection.ltr,
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: AppColors.homeHeroXp,
                                        fontWeight: FontWeight.w700,
                                        fontSize: AppSizes.font(
                                          9,
                                          min: 9,
                                          max: 10,
                                        ),
                                      ),
                                ),
                              ),
                              SizedBox(width: AppSizes.s6),
                              Flexible(
                                child: Text(
                                  currentXpLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.end,
                                  textDirection: TextDirection.ltr,
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: AppColors.homeHeroXp,
                                        fontSize: AppSizes.font(
                                          9,
                                          min: 9,
                                          max: 10,
                                        ),
                                      ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: AppSizes.s4),
                          AppProgressBar(
                            value: levelProgress,
                            height: AppSizes.scale(5),
                            trackColor: AppColors.homeHeroProgressTrack,
                            gradient: const LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [
                                AppColors.homeHeroProgressStart,
                                AppColors.homeHeroProgressEnd,
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: pieceGap),
                    SizedBox(
                      width: pieceColumnWidth,
                      height: pieceAreaHeight,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: EdgeInsets.only(bottom: AppSizes.scale(1)),
                          child: ChessPieceWidget(
                            piece: piece,
                            // Keep the existing total-XP progression unchanged.
                            bandFill: bandFill,
                            skinKey: skinKey,
                            semanticLabel: pieceName,
                            size: pieceColumnWidth,
                            enableOnboardingEffects: true,
                            showAmbientGlow: true,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
