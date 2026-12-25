import 'package:intl/intl.dart' as intl;
import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_label_mappers.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/domain/age_calculator.dart';
import 'package:life_game/core/enums/request_status_enum.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/features/business/presentation/controllers/business_controller.dart';
import 'package:life_game/features/focus/presentation/focus_navigation.dart';
import 'package:life_game/features/home/presentation/controllers/home_controller.dart';
import 'package:life_game/features/home/presentation/widgets/home_character_status.dart';
import 'package:life_game/features/home/presentation/widgets/home_daily_performance.dart';
import 'package:life_game/features/home/presentation/widgets/home_focus_card.dart';
import 'package:life_game/features/home/presentation/widgets/home_header_widgets.dart';
import 'package:life_game/features/home/presentation/widgets/home_life_development.dart';
import 'package:life_game/features/onboarding/presentation/controllers/profile_controller.dart';
import 'package:life_game/features/profile/presentation/controllers/inventory_controller.dart';
import 'package:provider/provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({required this.onOpenProfile, super.key});

  final VoidCallback onOpenProfile;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  static final intl.NumberFormat _numberFormat =
      intl.NumberFormat.decimalPattern('en');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<HomeController>().refresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final home = context.watch<HomeController>();
    final business = context.watch<BusinessController>();
    final profile = context.watch<ProfileController>().profile;
    final inventory = context.watch<InventoryController>();
    final clock = context.read<GuardedClock>();
    final name = profile?.name ?? strings.profileNotAvailable;
    final birthDate = profile == null
        ? null
        : AgeCalculator.tryFromDayKey(profile.birthDay);
    final age = birthDate == null
        ? null
        : AgeCalculator.tryAgeOn(birthDate, clock.now());
    final pieceName = AppLabelMappers.pieceName(strings, home.piece);
    // The inventory selection is the active title; retain the level-derived
    // title as a safe fallback while Hive defaults are being initialized.
    final titleName = AppLabelMappers.titleName(
      strings,
      inventory.selectedTitle ?? home.titleKey,
      fallback: strings.titleApprentice,
    );
    final number = _numberFormat;
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.appName),
        actions: [
          StreakBadge(days: home.currentStreak),
          IconButton(
            tooltip: strings.homeProfileTooltip,
            onPressed: widget.onOpenProfile,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            icon: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    context.palette.surface,
                    Color.lerp(
                      context.palette.surface,
                      context.palette.gold,
                      0.13,
                    )!,
                  ],
                ),
                border: Border.all(
                  color: Color.lerp(
                    context.palette.outline,
                    context.palette.gold,
                    0.5,
                  )!,
                ),
              ),
              child: AppSvgIcon(
                AppAssets.iconUser,
                size: 18,
                color: context.palette.gold,
              ),
            ),
          ),
          AppSizes.gapW8,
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
        child: SafeArea(
          child: AppContentWidth(
            maxWidth: 480,
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                AppSizes.s16,
                AppSizes.s12,
                AppSizes.s16,
                AppSizes.s24,
              ),
              children: [
                HomeGreeting(name: profile?.name),
                SizedBox(height: AppSizes.s8),
                CharacterStatus(
                  name: name,
                  age: age,
                  level: home.level,
                  piece: home.piece,
                  pieceName: pieceName,
                  titleName: titleName,
                  totalXp: home.totalCharacterXp,
                  currentLevelXp: home.pointsInLevel,
                  levelProgress: home.levelProgress,
                  bandFill: home.pieceBandFill,
                  skinKey: inventory.selectedSkin,
                  numberFormat: number,
                ),
                SizedBox(height: AppSizes.homeSectionGap),
                FocusCard(
                  attention: home.attention,
                  displayedAttention: home.displayedAttention,
                  zoneName: AppLabelMappers.zoneName(
                    strings,
                    home.attentionZone,
                  ),
                  onSpend: () => FocusNavigation.openSpend(context),
                  onRecover: () => FocusNavigation.openRecover(context),
                ),
                SizedBox(height: AppSizes.homeSectionGap),
                LifeDevelopment(
                  foundationLevel: home.foundationLevel,
                  foundationProgress: home.foundationProgress,
                  professionLevel: home.professionLevel,
                  professionProgress: home.professionProgress,
                  businessLevel: business.summary.businessLevel,
                  businessProgress: business.overallProgress,
                  businessUnavailable:
                      business.status == RequestStatusEnum.failure,
                  planLevel: home.planLevel,
                  planProgress: home.planProgress,
                ),
                SizedBox(height: AppSizes.homeSectionGap),
                DailyPerformance(
                  xp: home.dailyCharacterXp,
                  tierName: AppLabelMappers.dayTierName(
                    strings,
                    home.dailyTier,
                  ),
                  remaining: home.remainingToNextTier,
                  nextTierName: home.nextTier == null
                      ? null
                      : AppLabelMappers.dayTierName(strings, home.nextTier!),
                  blockerHint: () {
                    final progress = home.dailyProgress;
                    if (progress.remaining != 0 || progress.nextTier == null) {
                      return null;
                    }
                    if (!progress.epicSalesMet) {
                      return strings.epicSalesHint(
                        (progress.requirements.epicMinSalesCents / 100)
                            .toStringAsFixed(
                              progress.requirements.epicMinSalesCents % 100 == 0
                                  ? 0
                                  : 2,
                            ),
                      );
                    }
                    if (!progress.legendaryHeartMet) {
                      return strings.legendaryHeartHint(
                        progress.requirements.legendaryMinHeartSkillXp,
                      );
                    }
                    return null;
                  }(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
