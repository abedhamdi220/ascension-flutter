import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' as intl;
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/domain/age_calculator.dart';
import 'package:life_game/core/enums/attention_zone_enum.dart';
import 'package:life_game/core/enums/chess_piece_enum.dart';
import 'package:life_game/core/enums/day_tier_enum.dart';
import 'package:life_game/core/enums/request_status_enum.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/core/widgets/app_progress_bar.dart';
import 'package:life_game/core/widgets/attention_bar.dart';
import 'package:life_game/core/widgets/chess_piece_widget.dart';
import 'package:life_game/core/widgets/level_ring.dart';
import 'package:life_game/features/home/presentation/controllers/home_controller.dart';
import 'package:life_game/features/focus/presentation/focus_navigation.dart';
import 'package:life_game/features/business/presentation/controllers/business_controller.dart';
import 'package:life_game/features/onboarding/presentation/controllers/profile_controller.dart';
import 'package:life_game/features/profile/presentation/controllers/inventory_controller.dart';
import 'package:life_game/core/constants/app_strings.dart';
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
    final pieceName = _pieceName(strings, home.piece);
    // The inventory selection is the active title; retain the level-derived
    // title as a safe fallback while Hive defaults are being initialized.
    final titleName = _titleName(
      strings,
      inventory.selectedTitle ?? home.titleKey,
    );
    final number = _numberFormat;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.appName),
        actions: [
          _StreakBadge(days: home.currentStreak),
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
        decoration: Theme.of(context).brightness == Brightness.light
            ? const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.lightPageBackgroundStart,
              AppColors.lightPageBackgroundEnd,
            ],
          ),
        )
            : BoxDecoration(color: context.palette.background),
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
                _HomeGreeting(name: profile?.name),
                SizedBox(height: AppSizes.s8),
                _CharacterStatus(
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
                _FocusCard(
                  attention: home.attention,
                  displayedAttention: home.displayedAttention,
                  zoneName: _zoneName(strings, home.attentionZone),
                  onSpend: () => FocusNavigation.openSpend(context),
                  onRecover: () => FocusNavigation.openRecover(context),
                ),
                SizedBox(height: AppSizes.homeSectionGap),
                _LifeDevelopment(
                  foundationLevel: home.foundationLevel,
                  foundationProgress: home.foundationProgress,
                  professionLevel: home.professionLevel,
                  professionProgress: home.professionProgress,
                  businessLevel: business.summary.businessLevel,
                  businessProgress: business.overallProgress,
                  businessUnavailable: business.status == RequestStatusEnum.failure,
                  planLevel: home.planLevel,
                  planProgress: home.planProgress,
                ),
                SizedBox(height: AppSizes.homeSectionGap),
                _DailyPerformance(
                  xp: home.dailyCharacterXp,
                  tierName: _tierName(strings, home.dailyTier),
                  remaining: home.remainingToNextTier,
                  nextTierName: home.nextTier == null
                      ? null
                      : _tierName(strings, home.nextTier!),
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

class _StreakBadge extends StatelessWidget {
  const _StreakBadge({required this.days});

  static final intl.NumberFormat _numberFormat =
  intl.NumberFormat.decimalPattern('en');

  final int days;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final strings = AppStrings.instance;
    return Semantics(
      label: strings.homeStreakSemantics(days),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppSizes.s10,
          vertical: AppSizes.s6,
        ),
        decoration: BoxDecoration(
          color: Color.lerp(p.surface, p.gold, 0.10)!,
          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
          border: Border.all(
            color: Color.lerp(p.outline, p.gold, 0.45)!,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppSvgIcon(AppAssets.iconFlame, size: AppSizes.iconS),
            AppSizes.gapW4,
            Text(
              '${_numberFormat.format(days)} ${strings.homeStreakUnit}',
              maxLines: 1,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: p.gold,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeGreeting extends StatelessWidget {
  const _HomeGreeting({required this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final p = context.palette;

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final isCompact = constraints.maxWidth < 340 || textScale > 1.15;
        final greetingText = Text(
          strings.homeGreeting(name),
          softWrap: true,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: p.onSurface,
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
        );
        final taglineText = Text(
          strings.homeJourneyTagline,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: p.gold,
            fontSize: AppSizes.font(9, min: 9, max: 10),
            fontWeight: FontWeight.w700,
            letterSpacing: 1.15,
          ),
        );
        final continuesText = Text(
          strings.homeJourneyContinues,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: isCompact ? TextAlign.start : TextAlign.end,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: p.muted,
            fontSize: AppSizes.font(9, min: 9, max: 10),
          ),
        );

        if (isCompact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              taglineText,
              SizedBox(height: AppSizes.s4),
              greetingText,
              SizedBox(height: AppSizes.s4),
              continuesText,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  taglineText,
                  SizedBox(height: AppSizes.s4),
                  greetingText,
                ],
              ),
            ),
            AppSizes.gapW8,
            Expanded(
              flex: 1,
              child: Padding(
                padding: EdgeInsets.only(bottom: AppSizes.s4),
                child: continuesText,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.titleMedium?.copyWith(
      fontSize: AppSizes.font(13, min: 12, max: 13),
      fontWeight: FontWeight.w700,
    ),
  );
}

class _CharacterStatus extends StatelessWidget {
  const _CharacterStatus({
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
                  cacheWidth: math.min(
                    (availableWidth *
                            MediaQuery.devicePixelRatioOf(context))
                        .ceil(),
                    1600,
                  ).toInt(),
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
                              maxWidth: availableWidth -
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
                              borderRadius: BorderRadius.circular(AppSizes.radiusPill),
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
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: AppColors.homeHeroPillText,
                                  fontWeight: FontWeight.w800,
                                  fontSize: AppSizes.font(8, min: 8, max: 9),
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
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontFamily: AppFontFamilies.brand,
                              fontSize: AppSizes.font(21, min: 18, max: 23),
                              height: 1.12,
                              color: AppColors.homeHeroTitle,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: AppSizes.s4),
                          Text(
                            age == null ? name : '$name · ${strings.homeAgeLine(age!)}',
                            softWrap: true,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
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
                                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: AppColors.homeHeroXp,
                                    fontWeight: FontWeight.w700,
                                    fontSize: AppSizes.font(9, min: 9, max: 10),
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
                                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: AppColors.homeHeroXp,
                                    fontSize: AppSizes.font(9, min: 9, max: 10),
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

class _FocusCard extends StatelessWidget {
  const _FocusCard({
    required this.attention,
    required this.displayedAttention,
    required this.zoneName,
    required this.onSpend,
    required this.onRecover,
  });

  final double attention;
  final int displayedAttention;
  final String zoneName;
  final VoidCallback? onSpend;
  final VoidCallback? onRecover;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final p = context.palette;
    final isLight = Theme.of(context).brightness == Brightness.light;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.s12,
        vertical: AppSizes.scale(11),
      ),
      decoration: BoxDecoration(
        color: isLight ? AppColors.homeFocusLightBackground : null,
        gradient: isLight
            ? null
            : const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            AppColors.homeFocusDarkStart,
            AppColors.homeFocusDarkEnd,
          ],
        ),
        borderRadius: BorderRadius.circular(AppSizes.scale(16)),
        border: Border.all(
          color: isLight
              ? AppColors.homeFocusLightBorder
              : AppColors.homeFocusDarkBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      strings.homeCurrentState.toUpperCase(),
                      maxLines: 1,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: isLight
                            ? AppColors.homeFocusLightLabel
                            : AppColors.homeFocusDarkLabel,
                        fontWeight: FontWeight.w700,
                        fontSize: AppSizes.font(8, min: 8, max: 9),
                        letterSpacing: 1.7,
                      ),
                    ),
                    SizedBox(height: AppSizes.s4),
                    Text(
                      '${strings.homeFocus} · $zoneName',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: isLight
                            ? AppColors.homeFocusLightTitle
                            : p.onSurface,
                        fontSize: AppSizes.font(11, min: 10, max: 11),
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: AppSizes.s8),
              Row(
                textDirection: TextDirection.ltr,
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '$displayedAttention',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontFamily: AppFontFamilies.brand,
                      color: isLight
                          ? AppColors.homeFocusLightScore
                          : AppColors.homeFocusDarkScore,
                      fontSize: AppSizes.font(23, min: 22, max: 24),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    ' /100',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: p.muted,
                      fontSize: AppSizes.font(10, min: 9, max: 10),
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: AppSizes.s6),
          AttentionBar(
            value: attention,
            barHeight: AppSizes.scale(8),
            segmentGap: AppSizes.scale(3),
            segmentRadius: AppSizes.radiusPill,
            markerHeight: AppSizes.scale(18),
            markerWidth: AppSizes.scale(3),
            markerTop: 0,
            markerRadius: AppSizes.scale(2),
          ),
          SizedBox(height: AppSizes.s4),
          // The application uses an English LTR layout: Spend is the
          // leading action and Recover follows it. Callback ownership remains
          // unchanged; this only removes the forced RTL row direction.
          Row(
            textDirection: TextDirection.ltr,
            children: [
              Expanded(
                child: _FocusCardActionButton(
                  label: strings.homeSpendFocus,
                  onPressed: onSpend,
                  backgroundColor: isLight
                      ? AppColors.homeFocusLightButton
                      : AppColors.homeFocusDarkButton,
                  foregroundColor: isLight
                      ? AppColors.homeFocusLightButtonText
                      : AppColors.homeFocusDarkButtonText,
                  borderColor: isLight
                      ? AppColors.homeFocusLightButtonBorder
                      : AppColors.homeFocusDarkButtonBorder,
                  disabledBackgroundColor: p.outline,
                  disabledForegroundColor: p.muted,
                ),
              ),
              SizedBox(width: AppSizes.scale(7)),
              Expanded(
                child: _FocusCardActionButton(
                  label: strings.homeRecoverFocus,
                  onPressed: onRecover,
                  backgroundColor: isLight
                      ? AppColors.homeFocusLightOutlineButton
                      : AppColors.homeFocusDarkStart,
                  foregroundColor: isLight
                      ? AppColors.homeFocusLightButtonText
                      : AppColors.homeFocusDarkOutlineText,
                  borderColor: isLight
                      ? AppColors.homeFocusLightButtonBorder
                      : AppColors.homeFocusDarkButtonBorder,
                  disabledBackgroundColor: isLight
                      ? AppColors.homeFocusLightOutlineButton
                      : AppColors.homeFocusDarkStart,
                  disabledForegroundColor: p.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FocusCardActionButton extends StatelessWidget {
  const _FocusCardActionButton({
    required this.label,
    required this.onPressed,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.borderColor,
    required this.disabledBackgroundColor,
    required this.disabledForegroundColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;
  final Color disabledBackgroundColor;
  final Color disabledForegroundColor;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final palette = context.palette;
    final visualHeight = math.max(
      AppSizes.scale(34),
      MediaQuery.textScalerOf(context).scale(10) + AppSizes.s10,
    ).toDouble();
    final hitHeight = math.max(
      AppSizes.minimumInteractiveDimension,
      visualHeight,
    ).toDouble();
    final radius = BorderRadius.circular(AppSizes.scale(10));

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onPressed,
          borderRadius: radius,
          child: SizedBox(
            height: hitHeight,
            child: Center(
              child: Ink(
                width: double.infinity,
                height: visualHeight,
                decoration: BoxDecoration(
                  color: enabled ? backgroundColor : disabledBackgroundColor,
                  borderRadius: radius,
                  border: Border.all(
                    color: enabled ? borderColor : palette.outline,
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSizes.scale(7)),
                  child: Center(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: enabled
                            ? foregroundColor
                            : disabledForegroundColor,
                        fontSize: AppSizes.font(10, min: 9, max: 10),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LifeDevelopment extends StatelessWidget {
  const _LifeDevelopment({
    required this.foundationLevel,
    required this.foundationProgress,
    required this.professionLevel,
    required this.professionProgress,
    required this.businessLevel,
    required this.businessProgress,
    required this.businessUnavailable,
    required this.planLevel,
    required this.planProgress,
  });

  final int foundationLevel;
  final double foundationProgress;
  final int professionLevel;
  final double professionProgress;
  final int businessLevel;
  final double businessProgress;
  final bool businessUnavailable;
  final int planLevel;
  final double planProgress;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final p = context.palette;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final items = <_DevelopmentItemData>[
      _DevelopmentItemData(
        strings.homeFoundation,
        AppAssets.iconFoundation,
        p.zoneDeepFocus,
        foundationProgress,
        foundationLevel,
      ),
      _DevelopmentItemData(
        strings.homeProfession,
        AppAssets.iconStar,
        p.zoneSustained,
        professionProgress,
        professionLevel,
      ),
      _DevelopmentItemData(
        strings.homeBusiness,
        AppAssets.iconBusiness,
        p.zoneFragmented,
        businessProgress,
        businessLevel,
        unavailable: businessUnavailable,
      ),
      _DevelopmentItemData(
        strings.homePlan,
        AppAssets.iconTarget,
        AppColors.homePlanAccent,
        planProgress,
        planLevel,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: _SectionLabel(text: strings.homeLifeDevelopment)),
            Text(
              strings.homeFourPillars,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: p.muted,
                fontSize: AppSizes.font(11, min: 10, max: 11),
              ),
            ),
          ],
        ),
        AppSizes.gapH8,
        LayoutBuilder(
          builder: (context, constraints) {
            final horizontalGap = AppSizes.scale(2);
            final itemWidth = (constraints.maxWidth / items.length)
                .clamp(0.0, double.infinity)
                .toDouble();
            final ringSize = math.min(
              AppSizes.scale(47),
              (itemWidth - horizontalGap * 2).clamp(0.0, double.infinity),
            ).toDouble();

            return Container(
              padding: EdgeInsets.fromLTRB(
                AppSizes.scale(5),
                AppSizes.scale(8),
                AppSizes.scale(5),
                AppSizes.scale(6),
              ),
              decoration: BoxDecoration(
                color: isLight
                    ? AppColors.homeStatsLightBackground
                    : AppColors.homeStatsDarkBackground,
                borderRadius: BorderRadius.circular(AppSizes.scale(15)),
                border: Border.all(
                  color: isLight
                      ? AppColors.homeStatsLightBorder
                      : AppColors.homeStatsDarkBorder,
                ),
              ),
              child: Row(
                // Keep the declared pillar order left-to-right for the
                // English application: Foundation, Profession, Business, Plan.
                textDirection: TextDirection.ltr,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: items
                    .map(
                      (item) => Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalGap,
                      ),
                      child: _DevelopmentItem(
                        data: item,
                        ringSize: ringSize,
                      ),
                    ),
                  ),
                )
                    .toList(growable: false),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _DevelopmentItemData {
  const _DevelopmentItemData(
      this.name,
      this.iconAssetPath,
      this.color,
      this.progress,
      this.level, {
        this.unavailable = false,
      });

  final String name;
  final String iconAssetPath;
  final Color color;
  final double progress;
  final int level;
  final bool unavailable;
}

class _DevelopmentItem extends StatelessWidget {
  const _DevelopmentItem({required this.data, required this.ringSize});

  final _DevelopmentItemData data;
  final double ringSize;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final strings = AppStrings.instance;
    final isLight = Theme.of(context).brightness == Brightness.light;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LevelRing(
          value: data.progress,
          size: ringSize,
          strokeWidth: AppSizes.scale(7),
          color: isLight ? AppColors.homeStatsLightRing : data.color,
          trackColor: isLight
              ? AppColors.homeStatsLightRingTrack
              : AppColors.homeStatsDarkRingTrack,
          innerColor: isLight
              ? AppColors.homeStatsLightBackground
              : AppColors.homeStatsDarkRingCenter,
          innerInset: AppSizes.scale(7),
          showGlow: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppSvgIcon(
                data.iconAssetPath,
                size: AppSizes.scale(18),
                color: data.color,
              ),
              SizedBox(height: AppSizes.scale(1)),
              Text(
                data.unavailable ? '—' : '${(data.progress * 100).round()}%',
                maxLines: 1,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: AppSizes.font(13, min: 11, max: 13),
                  height: 1.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: AppSizes.s4),
        Text(
          data.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontSize: AppSizes.font(9, min: 9, max: 10),
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          data.unavailable
              ? 'Unavailable'
              : strings.homeLevelShort(data.level),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: p.muted,
            fontSize: AppSizes.font(8, min: 8, max: 9),
          ),
        ),
      ],
    );
  }
}

class _DailyPerformance extends StatelessWidget {
  const _DailyPerformance({
    required this.xp,
    required this.tierName,
    required this.remaining,
    required this.nextTierName,
    this.blockerHint,
  });

  final int xp;
  final String tierName;
  final int? remaining;
  final String? nextTierName;
  final String? blockerHint;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final p = context.palette;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final remainingXp = remaining;
    final targetTierName = nextTierName;
    final hint = blockerHint;
    final remainingLabel = remainingXp == null || targetTierName == null
        ? strings.homeTopRankReached
        : (hint ?? strings.homeRemainingToTier(remainingXp, targetTierName));

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 320;
        return Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: AppSizes.s12,
            vertical: AppSizes.s10,
          ),
          decoration: BoxDecoration(
            // Editorial daily-performance strip from the V11.4 reference design.
            color: isLight ? AppColors.colorFFF6F0E6 : AppColors.foundationAddDarkBackground,
            borderRadius: BorderRadius.circular(AppSizes.scale(12)),
            border: BorderDirectional(
              start: BorderSide(
                color: isLight
                    ? AppColors.colorFFB08B52
                    : AppColors.colorFFA98B59,
                width: AppSizes.scale(2),
              ),
            ),
          ),
          child: isNarrow
              ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _DailyPerformanceDetails(
                xp: xp,
                tierName: tierName,
                muted: p.muted,
                foreground: p.onSurface,
              ),
              SizedBox(height: AppSizes.s6),
              Text(
                remainingLabel,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.muted,
                  fontSize: AppSizes.font(9, min: 9, max: 10),
                  height: 1.25,
                ),
              ),
            ],
          )
              : Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: _DailyPerformanceDetails(
                  xp: xp,
                  tierName: tierName,
                  muted: p.muted,
                  foreground: p.onSurface,
                ),
              ),
              SizedBox(width: AppSizes.s8),
              Flexible(
                child: Text(
                  remainingLabel,
                  textAlign: TextAlign.end,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.muted,
                    fontSize: AppSizes.font(9, min: 9, max: 10),
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DailyPerformanceDetails extends StatelessWidget {
  const _DailyPerformanceDetails({
    required this.xp,
    required this.tierName,
    required this.muted,
    required this.foreground,
  });

  final int xp;
  final String tierName;
  final Color muted;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          strings.homeDailyPerformance.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: muted,
            fontSize: AppSizes.font(9, min: 9, max: 10),
            letterSpacing: 1.0,
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
        ),
        SizedBox(height: AppSizes.s4),
        Text(
          strings.homeDailyXp(xp, tierName),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: foreground,
            fontSize: AppSizes.font(12, min: 11, max: 13),
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
        ),
      ],
    );
  }
}

String _pieceName(AppStrings strings, ChessPieceEnum piece) => switch (piece) {
  ChessPieceEnum.pawn => strings.piecePawn,
  ChessPieceEnum.knight => strings.pieceKnight,
  ChessPieceEnum.bishop => strings.pieceBishop,
  ChessPieceEnum.rook => strings.pieceRook,
  ChessPieceEnum.queen => strings.pieceQueen,
  ChessPieceEnum.king => strings.pieceKing,
};

String _titleName(AppStrings strings, String key) => switch (key) {
  'apprentice' || 'titleApprentice' => strings.titleApprentice,
  'rising_knight' || 'titleRisingKnight' => strings.titleRisingKnight,
  'strategist' || 'titleStrategist' => strings.titleStrategist,
  'fortress' || 'titleFortress' => strings.titleFortress,
  'sovereign' || 'titleSovereign' => strings.titleSovereign,
  'grandmaster' || 'titleGrandmaster' => strings.titleGrandmaster,
  _ => strings.titleApprentice,
};

String _zoneName(AppStrings strings, AttentionZoneEnum zone) => switch (zone) {
  AttentionZoneEnum.deepFocus => strings.zoneDeepFocus,
  AttentionZoneEnum.sustained => strings.zoneSustained,
  AttentionZoneEnum.fragmented => strings.zoneFragmented,
  AttentionZoneEnum.popcorn => strings.zonePopcorn,
  AttentionZoneEnum.critical => strings.zoneCritical,
};

String _tierName(AppStrings strings, DayTierEnum tier) => switch (tier) {
  DayTierEnum.blackIron => strings.dailyBlackIron,
  DayTierEnum.bronze => strings.dailyBronze,
  DayTierEnum.silver => strings.dailySilver,
  DayTierEnum.gold => strings.dailyGold,
  DayTierEnum.epic => strings.dailyEpic,
  DayTierEnum.legendary => strings.dailyLegendary,
};