import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_label_mappers.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/enums/chess_piece_enum.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/theme/app_system_ui_overlay_style.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/features/home/presentation/controllers/home_controller.dart';
import 'package:life_game/features/onboarding/presentation/controllers/profile_controller.dart';
import 'package:life_game/features/profile/presentation/controllers/achievement_controller.dart';
import 'package:life_game/features/profile/presentation/controllers/inventory_controller.dart';
import 'package:life_game/features/profile/presentation/screens/achievements_screen.dart';
import 'package:life_game/features/profile/presentation/screens/inventory_screen.dart';
import 'package:life_game/features/profile/presentation/screens/statistics_screen.dart';
import 'package:life_game/features/profile/presentation/widgets/profile_cover_backdrop.dart';
import 'package:life_game/features/profile/presentation/widgets/profile_destination.dart';
import 'package:life_game/features/profile/presentation/widgets/profile_hero_header.dart';
import 'package:life_game/features/report/presentation/controllers/report_controller.dart';
import 'package:life_game/features/report/presentation/screens/daily_reports_screen.dart';
import 'package:life_game/features/settings/presentation/screens/settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({required this.onReplayOnboarding, super.key});

  final Future<void> Function() onReplayOnboarding;

  static const Color _darkIconColor = AppColors.focusSchulteHeaderArrow;
  static const Color _lightIconColor = AppColors.colorFF8A6837;

  Future<void> _open(BuildContext context, Widget page, String route) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: route),
        builder: (_) => page,
      ),
    );
  }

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
    final achievementsUnlockedCount = context
        .select<AchievementController, int>(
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

    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeTitle = AppLabelMappers.titleName(
      strings,
      selectedTitle ?? homeTitleKey,
    );
    final pieceName = AppLabelMappers.pieceName(strings, piece);
    final iconColor = isDark ? _darkIconColor : _lightIconColor;
    final reportsSubtitle = latestReport == null
        ? strings.profileNoReportsYet
        : strings.profileLatestReportSubtitle(
            AppLabelMappers.reportRankName(strings, latestReport.rank.tier),
          );
    final rowGap = SizedBox(height: AppSizes.scale(11));

    return Scaffold(
      backgroundColor: palette.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: const Border(),
        systemOverlayStyle: AppSystemUiOverlayStyle.forDarkBackdrop(
          palette: palette,
          isDark: isDark,
        ),
        title: Text(
          strings.profileTitle,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontFamily: AppFontFamilies.brand,
            fontWeight: FontWeight.w700,
            fontSize: AppSizes.font(21, min: 19, max: 22),
            color: AppColors.textPrimaryDark,
          ),
        ),
        actions: [
          Padding(
            padding: EdgeInsetsDirectional.only(end: AppSizes.s16),
            child: AppSvgIcon(
              AppAssets.iconTarget,
              size: AppSizes.scale(24),
              color: AppColors.focusSchulteHeaderArrow,
            ),
          ),
        ],
      ),
      body: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.background,
          gradient: isDark
              ? null
              : LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.lightPageBackgroundStart,
                    palette.background,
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
              child: const ProfileCoverBackdrop(),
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
                    ProfileHeroHeader(
                      profileName: profileName ?? strings.profileNoName,
                      level: level,
                      piece: piece,
                      pieceName: pieceName,
                      pieceBandFill: pieceBandFill,
                      skinKey: selectedSkin,
                      semanticLabel: activeTitle,
                      currentStreak: currentStreak,
                      chipBackground: palette.chipSelectedBackground,
                      chipBorder: palette.chipSelectedBorder,
                      chipTextColor: palette.chipSelectedText,
                      summaryTextColor: palette.textPrimary,
                    ),
                    SizedBox(height: AppSizes.scale(14)),
                    ProfileDestination(
                      title: strings.profileInventory,
                      subtitle:
                          '$inventoryUnlockedCount / $inventoryTotalCount ${strings.profileItems}',
                      titleColor: palette.textPrimary,
                      subtitleColor: palette.textMuted,
                      iconColor: iconColor,
                      onTap: () =>
                          _open(context, const InventoryScreen(), '/inventory'),
                    ),
                    rowGap,
                    ProfileDestination(
                      title: strings.profileAchievements,
                      subtitle:
                          '$achievementsUnlockedCount / $achievementsTotalCount',
                      titleColor: palette.textPrimary,
                      subtitleColor: palette.textMuted,
                      iconColor: iconColor,
                      onTap: () => _open(
                        context,
                        const AchievementsScreen(),
                        '/achievements',
                      ),
                    ),
                    rowGap,
                    ProfileDestination(
                      title: strings.profileStatistics,
                      subtitle: strings.profileStatisticsSubtitle,
                      titleColor: palette.textPrimary,
                      subtitleColor: palette.textMuted,
                      iconColor: iconColor,
                      onTap: () => _open(
                        context,
                        const StatisticsScreen(),
                        '/statistics',
                      ),
                    ),
                    rowGap,
                    ProfileDestination(
                      title: strings.profileReports,
                      subtitle: reportsSubtitle,
                      titleColor: palette.textPrimary,
                      subtitleColor: palette.textMuted,
                      iconColor: iconColor,
                      onTap: () => _open(
                        context,
                        const DailyReportsScreen(),
                        '/daily-reports',
                      ),
                    ),
                    rowGap,
                    ProfileDestination(
                      title: strings.profileSettings,
                      subtitle: '',
                      titleColor: palette.textPrimary,
                      subtitleColor: palette.textMuted,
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
