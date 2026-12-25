import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_label_mappers.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/enums/day_tier_enum.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/features/report/presentation/controllers/report_controller.dart';

class DailyReportScreen extends StatelessWidget {
  const DailyReportScreen({required this.dayKey, super.key});

  final String dayKey;

  static final NumberFormat _numbers = NumberFormat.decimalPattern('en');

  String _money(int cents) {
    final sign = cents < 0 ? '-' : '';
    final absolute = cents.abs();
    final major = _numbers.format(absolute ~/ 100);
    final minor = absolute % 100;
    return minor == 0
        ? '$sign\$$major'
        : '$sign\$$major.${minor.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final report = context.watch<ReportController>().reportForDay(dayKey);
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = palette.background;
    final cardBg = context.palette.cardBackground;
    final cardBorder = context.palette.cardBorder;
    final heroBorder = context.palette.chipSelectedBorder;
    final accentGold = isDark
        ? AppColors.onboardingLightCycleSelectedBorder
        : AppColors.focusSchulteStatLightAccent;
    final textPrimary = palette.textPrimary;
    final textMuted = palette.textMuted;

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        backgroundColor: scaffoldBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          strings.reportTitle,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontFamily: AppFontFamilies.brand,
            fontWeight: FontWeight.w700,
            fontSize: AppSizes.font(21, min: 19, max: 22),
            color: palette.appBarTitle,
          ),
        ),
      ),
      body: AppContentWidth(
        maxWidth: 480,
        child: ListView(
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSizes.s16,
            AppSizes.s12,
            AppSizes.s16,
            AppSizes.s32,
          ),
          children: [
            AppCard(
              flat: true,
              backgroundColor: cardBg,
              radius: AppSizes.scale(16),
              borderColor: heroBorder,
              padding: EdgeInsets.symmetric(
                horizontal: AppSizes.s16,
                vertical: AppSizes.scale(18),
              ),
              child: Column(
                children: [
                  Text(
                    strings.reportDailyRank,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: textMuted,
                      fontSize: AppSizes.scale(13),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  AppSizes.gapH8,
                  Text(
                    '${AppLabelMappers.reportRankName(strings, report.rank.tier)}!',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontFamily: AppFontFamilies.brand,
                      color: accentGold,
                      fontSize: AppSizes.scale(30),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  AppSizes.gapH4,
                  Text(
                    strings.reportXpRank(
                      _numbers.format(report.totalCharacterXp),
                      _rankRange(strings, report.rank.tier),
                    ),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: textMuted,
                      fontSize: AppSizes.scale(13),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  if (report.rank.nextTier == DayTierEnum.epic &&
                      report.totalCharacterXp > 20 &&
                      !report.rank.epicSalesMet) ...[
                    AppSizes.gapH4,
                    Text(
                      strings.epicSalesHint(
                        _money(report.rank.requirements.epicMinSalesCents)
                            .replaceFirst('\$', ''),
                      ),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: textMuted,
                        fontSize: AppSizes.scale(12),
                      ),
                    ),
                  ] else if (report.rank.nextTier == DayTierEnum.legendary &&
                      report.totalCharacterXp > 25 &&
                      !report.rank.legendaryHeartMet) ...[
                    AppSizes.gapH4,
                    Text(
                      strings.legendaryHeartHint(
                        report.rank.requirements.legendaryMinHeartSkillXp,
                      ),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: textMuted,
                        fontSize: AppSizes.scale(12),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            AppSizes.gapH12,
            _MetricRow(
              label: strings.reportTotalXp,
              value: '${_numbers.format(report.totalCharacterXp)} XP',
            ),
            AppSizes.gapH10,
            _MetricRow(
              label: strings.reportFocusPerformance,
              value:
                  '${AppLabelMappers.zoneName(strings, report.attentionZone)} · ${report.attention.floor()}%',
            ),
            AppSizes.gapH10,
            _MetricRow(
              label: strings.reportFoundationProgress,
              value: '+${_numbers.format(report.foundationCharacterXp)} XP',
            ),
            AppSizes.gapH10,
            _MetricRow(
              label: strings.reportProfessionProgress,
              value: '+${_numbers.format(report.professionCharacterXp)} XP',
            ),
            AppSizes.gapH10,
            _MetricRow(
              label: strings.reportBusinessProgress,
              value: strings.reportBusinessValue(
                report.newCustomers,
                _money(report.salesCents),
              ),
            ),
            AppSizes.gapH10,
            _MetricRow(
              label: strings.reportCompletedGoals,
              value: report.completedGoals.toString(),
            ),
            if (report.completedGoalNames.isNotEmpty) ...[
              AppSizes.gapH12,
              AppCard(
                flat: true,
                backgroundColor: cardBg,
                borderColor: cardBorder,
                radius: AppSizes.scale(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.reportCompletedGoalNames,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    AppSizes.gapH8,
                    ...report.completedGoalNames.map(
                      (name) => Padding(
                        padding: EdgeInsets.only(bottom: AppSizes.s4),
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle,
                              color: accentGold,
                              size: AppSizes.iconS,
                            ),
                            AppSizes.gapW8,
                            Expanded(
                              child: Text(
                                name,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: textPrimary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            AppSizes.gapH12,
            AppCard(
              flat: true,
              backgroundColor: cardBg,
              borderColor: cardBorder,
              radius: AppSizes.scale(16),
              child: Text(
                strings.reportMotivation,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: textMuted,
                  fontSize: AppSizes.scale(13),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _rankRange(AppStrings strings, DayTierEnum tier) => switch (tier) {
    DayTierEnum.blackIron => strings.reportRangeBlackIron,
    DayTierEnum.bronze => strings.reportRangeBronze,
    DayTierEnum.silver => strings.reportRangeSilver,
    DayTierEnum.gold => strings.reportRangeGold,
    DayTierEnum.epic => strings.reportRangeEpic,
    DayTierEnum.legendary => strings.reportRangeLegendary,
  };
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final cardBg = context.palette.cardBackground;
    final cardBorder = context.palette.cardBorder;
    final palette = context.palette;
    final textPrimary = palette.textPrimary;
    final textMuted = palette.textMuted;

    return AppCard(
      flat: true,
      backgroundColor: cardBg,
      borderColor: cardBorder,
      radius: AppSizes.scale(16),
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.scale(14),
        vertical: AppSizes.scale(12),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact =
              constraints.maxWidth < 280 ||
              MediaQuery.textScalerOf(context).scale(14) > 17.5;
          final labelText = Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: textMuted, fontSize: AppSizes.scale(14)),
          );
          final valueText = Text(
            value,
            textAlign: compact ? TextAlign.start : TextAlign.end,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: textPrimary,
              fontSize: AppSizes.scale(15),
              fontWeight: FontWeight.w600,
            ),
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [labelText, AppSizes.gapH4, valueText],
            );
          }

          return Row(
            children: [
              Expanded(child: labelText),
              AppSizes.gapW12,
              Flexible(child: valueText),
            ],
          );
        },
      ),
    );
  }
}
