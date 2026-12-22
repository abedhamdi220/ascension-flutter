import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/enums/chess_piece_enum.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/core/widgets/chess_piece_widget.dart';

class ProfileHeroHeader extends StatelessWidget {
  const ProfileHeroHeader({
    super.key,
    required this.profileName,
    required this.level,
    required this.piece,
    required this.pieceName,
    required this.pieceBandFill,
    required this.skinKey,
    required this.semanticLabel,
    required this.currentStreak,
    required this.chipBackground,
    required this.chipBorder,
    required this.chipTextColor,
    required this.summaryTextColor,
  });

  final String profileName;
  final int level;
  final ChessPieceEnum piece;
  final String pieceName;
  final double pieceBandFill;
  final String? skinKey;
  final String semanticLabel;
  final int currentStreak;
  final Color chipBackground;
  final Color chipBorder;
  final Color chipTextColor;
  final Color summaryTextColor;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ChessPieceWidget(
          piece: piece,
          bandFill: pieceBandFill,
          skinKey: skinKey,
          semanticLabel: semanticLabel,
          size: AppSizes.scale(84),
          enableOnboardingEffects: true,
          showAmbientGlow: true,
        ),
        AppSizes.gapH8,
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: profileName,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              TextSpan(text: ' · Level $level · $pieceName'),
            ],
          ),
          textAlign: TextAlign.center,
          softWrap: true,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: summaryTextColor,
            fontSize: AppSizes.font(15, min: 13.5, max: 16),
            fontWeight: FontWeight.w500,
          ),
        ),
        AppSizes.gapH8,
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: AppSizes.s10,
            vertical: AppSizes.scale(5),
          ),
          decoration: BoxDecoration(
            color: chipBackground,
            borderRadius: BorderRadius.circular(AppSizes.radiusPill),
            border: Border.all(color: chipBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppSvgIcon(
                AppAssets.iconFlame,
                size: AppSizes.scale(13),
                color: chipTextColor,
              ),
              AppSizes.gapW4,
              Text(
                strings.profileDaysStreak(currentStreak),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: chipTextColor,
                  fontSize: AppSizes.font(10.5, min: 9.5, max: 11.5),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
