import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/enums/day_tier_enum.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/empty_state.dart';
import 'package:life_game/features/report/presentation/controllers/report_controller.dart';
import 'package:life_game/features/report/presentation/screens/daily_report_screen.dart';

class DailyReportsScreen extends StatelessWidget {
  const DailyReportsScreen({super.key});

  static const Color _darkScaffoldBg = AppColors.colorFF101114;
  static const Color _darkTitleText = AppColors.focusSchulteHeaderDarkForeground;
  static const Color _lightTitleText = AppColors.focusSchulteStatLightForeground;

  static final NumberFormat _numbers = NumberFormat.decimalPattern('en');
  static final DateFormat _shortDate = DateFormat('EEE, MMM d', 'en');
  static final DateFormat _longDate = DateFormat('EEE, MMM d, yyyy', 'en');

  String _tierName(AppStrings strings, DayTierEnum tier) => switch (tier) {
    DayTierEnum.blackIron => strings.reportRankBlackIron,
    DayTierEnum.bronze => strings.reportRankBronze,
    DayTierEnum.silver => strings.reportRankSilver,
    DayTierEnum.gold => strings.reportRankGold,
    DayTierEnum.epic => strings.reportRankEpic,
    DayTierEnum.legendary => strings.reportRankLegendary,
  };

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ReportController>();
    final strings = AppStrings.instance;
    final days = controller.availableDayKeys;
    final todayKey = controller.todayDayKey;
    final yesterdayKey = DayKey.shift(todayKey, -1);
    final currentYear = DayKey.parse(todayKey).year;
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = isDark ? _darkScaffoldBg : palette.background;
    final cardBg = isDark
        ? AppColors.editorialCardDarkBackground
        : AppColors.editorialCardLightBackground;
    final cardBorder = isDark
        ? AppColors.editorialCardDarkBorder
        : AppColors.editorialCardLightBorder;
    final textPrimary = isDark
        ? AppColors.focusSchulteStatDarkForeground
        : AppColors.skillTreeHeroLightTitle;
    final textMuted = isDark
        ? AppColors.focusMutedDark
        : AppColors.focusMutedLight;
    final accentGold = isDark
        ? AppColors.onboardingLightCycleSelectedBorder
        : AppColors.focusSchulteStatLightAccent;

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        backgroundColor: scaffoldBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          strings.dailyReportsTitle,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontFamily: AppFontFamilies.brand,
            fontWeight: FontWeight.w700,
            fontSize: AppSizes.font(21, min: 19, max: 22),
            color: isDark ? _darkTitleText : _lightTitleText,
          ),
        ),
      ),
      body: AppContentWidth(
        maxWidth: 480,
        child: RefreshIndicator(
          onRefresh: controller.refresh,
          child: days.isEmpty
              ? LayoutBuilder(
            builder: (context, constraints) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: constraints.maxHeight,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSizes.s16),
                      child: EmptyState(
                        title: strings.reportNoReports,
                        message: strings.reportNoReportsBody,
                        iconWidget: Icon(
                          Icons.assessment_outlined,
                          size: AppSizes.iconXL,
                          color: accentGold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          )
              : ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSizes.s16,
              AppSizes.s12,
              AppSizes.s16,
              AppSizes.s32,
            ),
            itemCount: days.length,
            itemBuilder: (context, index) {
              final dayKey = days[index];
              final report = controller.reportForDay(dayKey);
              final parsedDate = DayKey.parse(dayKey);
              final date = dayKey == todayKey
                  ? 'Today'
                  : dayKey == yesterdayKey
                  ? 'Yesterday'
                  : parsedDate.year == currentYear
                  ? _shortDate.format(parsedDate)
                  : _longDate.format(parsedDate);
              final isHighlighted =
                  report.rank.tier == DayTierEnum.gold ||
                  report.rank.tier == DayTierEnum.epic ||
                  report.rank.tier == DayTierEnum.legendary;

              return Padding(
                padding: EdgeInsets.only(bottom: AppSizes.scale(11)),
                child: AppCard(
                  flat: true,
                  backgroundColor: cardBg,
                  borderColor: cardBorder,
                  radius: AppSizes.scale(16),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      settings: const RouteSettings(
                        name: '/daily-report',
                      ),
                      builder: (_) => DailyReportScreen(dayKey: dayKey),
                    ),
                  ),
                  padding: EdgeInsetsDirectional.fromSTEB(
                    AppSizes.s16,
                    AppSizes.scale(14),
                    AppSizes.s16,
                    AppSizes.scale(14),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final compact =
                          constraints.maxWidth < 280 ||
                              MediaQuery.textScalerOf(context).scale(14) >
                                  17.5;
                      final summary = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            date,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                              color: textPrimary,
                              fontSize: AppSizes.scale(15),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          AppSizes.gapH4,
                          Text(
                            '${_numbers.format(report.totalCharacterXp)} XP',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                              color: textMuted,
                              fontSize: AppSizes.scale(13),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      );
                      final rankChip = _ReportRankChip(
                        label: _tierName(strings, report.rank.tier),
                        highlighted: isHighlighted,
                      );

                      if (compact) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            summary,
                            AppSizes.gapH8,
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: rankChip,
                            ),
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(child: summary),
                          AppSizes.gapW8,
                          rankChip,
                        ],
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}


class _ReportRankChip extends StatelessWidget {
  const _ReportRankChip({
    required this.label,
    required this.highlighted,
  });

  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = highlighted
        ? (isDark ? AppColors.darkChipSelectedBackground : AppColors.lightChipSelectedBackground)
        : (isDark ? AppColors.darkChipBackground : AppColors.lightChipBackground);
    final border = highlighted
        ? (isDark ? AppColors.darkChipSelectedBorder : AppColors.lightChipSelectedBorder)
        : (isDark ? AppColors.darkChipBorder : AppColors.lightChipBorder);
    final foreground = highlighted
        ? (isDark ? AppColors.darkChipSelectedText : AppColors.lightChipSelectedText)
        : (isDark ? AppColors.darkChipText : AppColors.lightChipText);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.s12,
        vertical: AppSizes.scale(5),
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: foreground,
          fontSize: AppSizes.scale(12),
          fontWeight: highlighted ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    );
  }
}