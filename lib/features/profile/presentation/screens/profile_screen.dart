import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/enums/chess_piece_enum.dart';
import 'package:life_game/core/enums/day_tier_enum.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/core/widgets/chess_piece_widget.dart';
import 'package:life_game/features/home/presentation/controllers/home_controller.dart';
import 'package:life_game/features/onboarding/presentation/controllers/profile_controller.dart';
import 'package:life_game/features/profile/presentation/controllers/achievement_controller.dart';
import 'package:life_game/features/profile/presentation/controllers/inventory_controller.dart';
import 'package:life_game/features/profile/presentation/screens/achievements_screen.dart';
import 'package:life_game/features/profile/presentation/screens/inventory_screen.dart';
import 'package:life_game/features/profile/presentation/screens/statistics_screen.dart';
import 'package:life_game/features/report/presentation/controllers/report_controller.dart';
import 'package:life_game/features/report/presentation/screens/daily_reports_screen.dart';
import 'package:life_game/features/settings/presentation/screens/settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({required this.onReplayOnboarding, super.key});

  final Future<void> Function() onReplayOnboarding;

  static const Color _darkScaffoldBg = AppColors.colorFF101114;
  static const Color _darkIconColor = AppColors.focusSchulteHeaderArrow;
  static const Color _lightIconColor = AppColors.colorFF8A6837;

  static const Color _darkChipBg = AppColors.onboardingDarkCycleSelectedBackground;
  static const Color _darkChipBorder = AppColors.onboardingDarkCycleSelectedBorder;
  static const Color _darkChipText = AppColors.onboardingDarkCycleSelectedForeground;

  static const Color _lightChipBg = AppColors.onboardingLightCycleSelectedBackground;
  static const Color _lightChipBorder = AppColors.onboardingLightCycleSelectedBorder;
  static const Color _lightChipText = AppColors.onboardingLightCycleSelectedForeground;

  static const Color _darkRowTitle = AppColors.focusSchulteStatDarkForeground;
  static const Color _darkRowSubtitle = AppColors.focusMutedDark;
  static const Color _lightRowTitle = AppColors.skillTreeHeroLightTitle;
  static const Color _lightRowSubtitle = AppColors.focusMutedLight;

  Future<void> _open(BuildContext context, Widget page, String route) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: route),
        builder: (_) => page,
      ),
    );
  }

  String _titleName(AppStrings strings, String key) => switch (key) {
    'apprentice' || 'titleApprentice' => strings.titleApprentice,
    'rising_knight' || 'titleRisingKnight' => strings.titleRisingKnight,
    'strategist' || 'titleStrategist' => strings.titleStrategist,
    'fortress' || 'titleFortress' => strings.titleFortress,
    'sovereign' || 'titleSovereign' => strings.titleSovereign,
    'grandmaster' || 'titleGrandmaster' => strings.titleGrandmaster,
    _ => key,
  };

  String _pieceName(AppStrings strings, ChessPieceEnum piece) => switch (piece) {
    ChessPieceEnum.pawn => strings.piecePawn,
    ChessPieceEnum.knight => strings.pieceKnight,
    ChessPieceEnum.bishop => strings.pieceBishop,
    ChessPieceEnum.rook => strings.pieceRook,
    ChessPieceEnum.queen => strings.pieceQueen,
    ChessPieceEnum.king => strings.pieceKing,
  };

  String _reportRankName(AppStrings strings, DayTierEnum tier) => switch (tier) {
    DayTierEnum.blackIron => strings.reportRankBlackIron,
    DayTierEnum.bronze => strings.reportRankBronze,
    DayTierEnum.silver => strings.reportRankSilver,
    DayTierEnum.gold => strings.reportRankGold,
    DayTierEnum.epic => strings.reportRankEpic,
    DayTierEnum.legendary => strings.reportRankLegendary,
  };

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final profileName = context.select<ProfileController, String?>(
      (controller) => controller.profile?.name,
    );
    final piece = context.select<HomeController, ChessPieceEnum>(
      (controller) => controller.piece,
    );
    final pieceBandFill = context.select<HomeController, double>(
      (controller) => controller.pieceBandFill,
    );
    final level = context.select<HomeController, int>(
      (controller) => controller.level,
    );
    final homeTitleKey = context.select<HomeController, String>(
      (controller) => controller.titleKey,
    );
    final currentStreak = context.select<AchievementController, int>(
      (controller) => controller.streak.current,
    );
    final selectedSkin = context.select<InventoryController, String?>(
      (controller) => controller.selectedSkin,
    );
    final selectedTitle = context.select<InventoryController, String?>(
      (controller) => controller.selectedTitle,
    );
    final inventoryUnlockedCount = context.select<InventoryController, int>(
      (controller) => controller.unlockedCount,
    );
    final inventoryTotalCount = context.select<InventoryController, int>(
      (controller) => controller.totalCount,
    );
    final achievementsUnlockedCount =
        context.select<AchievementController, int>(
          (controller) => controller.unlockedCount,
        );
    final achievementsTotalCount = context.select<AchievementController, int>(
      (controller) => controller.totalCount,
    );
    // DailyReportRules.availableDayKeys returns keys sorted oldest -> newest.
    final latestDayKey = context.select<ReportController, String?>(
      (controller) => controller.availableDayKeys.isEmpty
          ? null
          : controller.availableDayKeys.last,
    );
    final latestReport = latestDayKey == null
        ? null
        : context.read<ReportController>().reportForDay(latestDayKey);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeTitle = _titleName(strings, selectedTitle ?? homeTitleKey);
    final pieceName = _pieceName(strings, piece);
    final iconColor = isDark ? _darkIconColor : _lightIconColor;
    final reportsSubtitle = latestReport == null
        ? strings.profileNoReportsYet
        : strings.profileLatestReportSubtitle(
            _reportRankName(strings, latestReport.rank.tier),
          );
    final rowGap = SizedBox(height: AppSizes.scale(11));

    return Scaffold(
      backgroundColor: isDark ? _darkScaffoldBg : context.palette.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: const Border(),
        title: Text(
          strings.profileTitle,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontFamily: AppFontFamilies.brand,
            fontWeight: FontWeight.w700,
            fontSize: AppSizes.font(21, min: 19, max: 22),
            color: isDark ? AppColors.focusSchulteHeaderDarkForeground : AppColors.focusSchulteStatLightForeground,
          ),
        ),
        actions: [
          Padding(
            padding: EdgeInsetsDirectional.only(end: AppSizes.s16),
            child: AppSvgIcon(
              AppAssets.iconTarget,
              size: AppSizes.scale(24),
              color: iconColor,
            ),
          ),
        ],
      ),
      body: DecoratedBox(
        decoration: isDark
            ? const BoxDecoration(color: _darkScaffoldBg)
            : const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.lightPageBackgroundStart,
                    AppColors.lightPageBackgroundEnd,
                  ],
                ),
              ),
        child: Stack(
          children: [
            // Exact V11.4 `.cvr.k1` backdrop behind the AppBar and chess piece.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: AppSizes.scale(250),
              child: const _ProfileCoverBackdrop(),
            ),
            SafeArea(
              top: false,
              child: AppContentWidth(
                maxWidth: 480,
                child: ListView(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    AppSizes.scale(15),
                    MediaQuery.paddingOf(context).top +
                        AppSizes.appBarHeight +
                        AppSizes.s8,
                    AppSizes.scale(15),
                    AppSizes.s32,
                  ),
                  children: [
                    _ProfileHeroHeader(
                      profileName: profileName ?? strings.profileNoName,
                      level: level,
                      piece: piece,
                      pieceName: pieceName,
                      pieceBandFill: pieceBandFill,
                      skinKey: selectedSkin,
                      semanticLabel: activeTitle,
                      currentStreak: currentStreak,
                      chipBackground: isDark ? _darkChipBg : _lightChipBg,
                      chipBorder: isDark ? _darkChipBorder : _lightChipBorder,
                      chipTextColor: isDark ? _darkChipText : _lightChipText,
                      summaryTextColor:
                          isDark ? _darkRowTitle : _lightRowTitle,
                    ),
                    SizedBox(height: AppSizes.scale(14)),
                    _ProfileDestination(
                      title: strings.profileInventory,
                      subtitle:
                          '$inventoryUnlockedCount / $inventoryTotalCount ${strings.profileItems}',
                      titleColor: isDark ? _darkRowTitle : _lightRowTitle,
                      subtitleColor:
                          isDark ? _darkRowSubtitle : _lightRowSubtitle,
                      iconColor: iconColor,
                      onTap: () => _open(
                        context,
                        const InventoryScreen(),
                        '/inventory',
                      ),
                    ),
                    rowGap,
                    _ProfileDestination(
                      title: strings.profileAchievements,
                      subtitle:
                          '$achievementsUnlockedCount / $achievementsTotalCount',
                      titleColor: isDark ? _darkRowTitle : _lightRowTitle,
                      subtitleColor:
                          isDark ? _darkRowSubtitle : _lightRowSubtitle,
                      iconColor: iconColor,
                      onTap: () => _open(
                        context,
                        const AchievementsScreen(),
                        '/achievements',
                      ),
                    ),
                    rowGap,
                    _ProfileDestination(
                      title: strings.profileStatistics,
                      subtitle: strings.profileStatisticsSubtitle,
                      titleColor: isDark ? _darkRowTitle : _lightRowTitle,
                      subtitleColor:
                          isDark ? _darkRowSubtitle : _lightRowSubtitle,
                      iconColor: iconColor,
                      onTap: () => _open(
                        context,
                        const StatisticsScreen(),
                        '/statistics',
                      ),
                    ),
                    rowGap,
                    _ProfileDestination(
                      title: strings.profileReports,
                      subtitle: reportsSubtitle,
                      titleColor: isDark ? _darkRowTitle : _lightRowTitle,
                      subtitleColor:
                          isDark ? _darkRowSubtitle : _lightRowSubtitle,
                      iconColor: iconColor,
                      onTap: () => _open(
                        context,
                        const DailyReportsScreen(),
                        '/daily-reports',
                      ),
                    ),
                    rowGap,
                    _ProfileDestination(
                      title: strings.profileSettings,
                      subtitle: '',
                      titleColor: isDark ? _darkRowTitle : _lightRowTitle,
                      subtitleColor:
                          isDark ? _darkRowSubtitle : _lightRowSubtitle,
                      iconColor: iconColor,
                      onTap: () => _open(
                        context,
                        SettingsScreen(onReplayOnboarding: onReplayOnboarding),
                        '/settings',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileCoverBackdrop extends StatelessWidget {
  const _ProfileCoverBackdrop();

  // Approximates CSS `filter: saturate(.72) contrast(1.07)`.
  static const ColorFilter _coverFilter = ColorFilter.matrix([
    0.835, 0.200, 0.020, 0, -9.0,
    0.059, 0.996, 0.020, 0, -9.0,
    0.059, 0.200, 0.796, 0, -9.0,
    0,     0,     0,     1,  0,
  ]);

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.45, 1.0],
          colors: [
            Colors.black,
            Colors.black,
            Colors.transparent,
          ],
        ).createShader(bounds),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColorFiltered(
              colorFilter: _coverFilter,
              child: Image.asset(
                AppAssets.coverSplash,
                fit: BoxFit.cover,
                alignment: const Alignment(0.38, 0), // 69% center
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.color22090A0B, // #090A0B22
                    AppColors.color70090A0B, // #090A0B70
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeroHeader extends StatelessWidget {
  const _ProfileHeroHeader({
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

class _ProfileDestination extends StatelessWidget {
  const _ProfileDestination({
    required this.title,
    required this.subtitle,
    required this.titleColor,
    required this.subtitleColor,
    required this.iconColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final Color titleColor;
  final Color subtitleColor;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AppCard(
      flat: true,
      onTap: onTap,
      backgroundColor: isDark
          ? AppColors.editorialCardDarkBackground
          : AppColors.editorialCardLightBackground,
      borderColor: isDark
          ? AppColors.editorialCardDarkBorder
          : AppColors.editorialCardLightBorder,
      radius: AppSizes.scale(16),
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.scale(14),
        vertical: AppSizes.scale(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: titleColor,
                    fontSize: AppSizes.font(15, min: 13.5, max: 16),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: subtitleColor,
                      fontSize: AppSizes.font(13, min: 11.5, max: 13.5),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: AppSizes.scale(10)),
          AppSvgIcon(
            AppAssets.iconArrowRight,
            size: AppSizes.scale(22),
            color: iconColor,
          ),
        ],
      ),
    );
  }
}
