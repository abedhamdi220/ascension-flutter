import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/enums/stats_period_enum.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/widgets/async_status_view.dart';
import 'package:life_game/core/models/statistics_data.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/features/profile/presentation/controllers/statistics_controller.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen>
    with WidgetsBindingObserver {
  static const Color _darkScaffoldBg = AppColors.colorFF101114;
  static const Color _darkTitleText =
      AppColors.focusSchulteHeaderDarkForeground;
  static const Color _lightTitleText =
      AppColors.focusSchulteStatLightForeground;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(context.read<StatisticsController>().refresh());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String _money(int cents) {
    final digits = cents % 100 == 0 ? 0 : 2;
    final value = cents.abs() / 100;
    final formatted = NumberFormat.currency(
      locale: 'en',
      symbol: '\$',
      decimalDigits: digits,
    ).format(value);
    if (cents > 0) return '+$formatted';
    if (cents < 0) return '−$formatted';
    return formatted;
  }

  String _fitness(int? percent, AppStrings strings) {
    if (percent == null) return strings.statisticsNoPreviousData;
    if (percent > 0) return '+$percent%';
    return '$percent%';
  }

  String _hours(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final controller = context.watch<StatisticsController>();
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = isDark ? _darkScaffoldBg : palette.background;
    final cardBg = isDark
        ? AppColors.editorialCardDarkBackground
        : AppColors.editorialCardLightBackground;
    final cardBorder = isDark
        ? AppColors.editorialCardDarkBorder
        : AppColors.editorialCardLightBorder;
    final sectionTitleColor = isDark
        ? AppColors.focusSchulteStatDarkForeground
        : AppColors.skillTreeHeroLightTitle;
    final mutedColor = isDark
        ? AppColors.focusMutedDark
        : AppColors.focusMutedLight;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final statCardAspectRatio = (1.43 / textScale.clamp(1.0, 1.65))
        .clamp(0.9, 1.43)
        .toDouble();

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        backgroundColor: scaffoldBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          strings.statisticsTitle,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontFamily: AppFontFamilies.brand,
            fontWeight: FontWeight.w700,
            fontSize: AppSizes.font(21, min: 19, max: 22),
            color: isDark ? _darkTitleText : _lightTitleText,
          ),
        ),
      ),
      body: AppContentWidth(
        maxWidth: 560,
        child: AsyncStatusView(
          status: controller.status,
          onRetry: () => unawaited(controller.refresh()),
          builder: (context) {
            final data = controller.data!;
            return RefreshIndicator(
              onRefresh: controller.refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsetsDirectional.fromSTEB(
                  AppSizes.s16,
                  AppSizes.s12,
                  AppSizes.s16,
                  AppSizes.s32,
                ),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _PeriodButton(
                          label: strings.statisticsWeek,
                          value: StatsPeriodEnum.week,
                          selected: controller.period,
                          onTap: controller.selectPeriod,
                        ),
                      ),
                      AppSizes.gapW8,
                      Expanded(
                        child: _PeriodButton(
                          label: strings.statisticsMonth,
                          value: StatsPeriodEnum.month,
                          selected: controller.period,
                          onTap: controller.selectPeriod,
                        ),
                      ),
                      AppSizes.gapW8,
                      Expanded(
                        child: _PeriodButton(
                          label: strings.statisticsYear,
                          value: StatsPeriodEnum.year,
                          selected: controller.period,
                          onTap: controller.selectPeriod,
                        ),
                      ),
                    ],
                  ),
                  AppSizes.gapH16,
                  AppCard(
                    flat: true,
                    backgroundColor: cardBg,
                    borderColor: cardBorder,
                    radius: AppSizes.scale(16),
                    padding: EdgeInsets.all(AppSizes.s16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.statisticsFocusChart,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: sectionTitleColor,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        AppSizes.gapH16,
                        _FocusChart(data: data),
                      ],
                    ),
                  ),
                  AppSizes.gapH12,
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: AppSizes.scale(10),
                    mainAxisSpacing: AppSizes.scale(10),
                    childAspectRatio: statCardAspectRatio,
                    children: [
                      _StatCard(
                        label: strings.statisticsFocusHours,
                        value: _hours(data.focusHours),
                      ),
                      _StatCard(
                        label: strings.statisticsLearningHours,
                        value: _hours(data.learningHours),
                      ),
                      _StatCard(
                        label: strings.statisticsSkillXp,
                        value: NumberFormat.decimalPattern('en')
                            .format(data.skillXp),
                      ),
                      _StatCard(
                        label: strings.statisticsFitnessGrowth,
                        value: _fitness(data.fitnessChangePercent, strings),
                      ),
                      _StatCard(
                        label: strings.statisticsBusinessGrowth,
                        value: _money(data.businessGrowthCents),
                      ),
                      _StatCard(
                        label: strings.statisticsCompletedGoals,
                        value: '${data.completedGoals}',
                      ),
                    ],
                  ),
                  if (data.focusHours == 0 &&
                      data.learningHours == 0 &&
                      data.skillXp == 0 &&
                      data.fitnessChangePercent == null &&
                      data.businessGrowthCents == 0 &&
                      data.completedGoals == 0) ...[
                    AppSizes.gapH16,
                    Text(
                      strings.statisticsNoData,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: mutedColor),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PeriodButton extends StatelessWidget {
  const _PeriodButton({
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final StatsPeriodEnum value;
  final StatsPeriodEnum selected;
  final ValueChanged<StatsPeriodEnum> onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSelected = selected == value;
    final bgColor = isSelected
        ? (isDark
              ? AppColors.darkChipSelectedBackground
              : AppColors.lightChipSelectedBackground)
        : (isDark
              ? AppColors.darkChipBackground
              : AppColors.lightChipBackground);
    final borderColor = isSelected
        ? (isDark
              ? AppColors.darkChipSelectedBorder
              : AppColors.lightChipSelectedBorder)
        : (isDark ? AppColors.darkChipBorder : AppColors.lightChipBorder);
    final textColor = isSelected
        ? (isDark
              ? AppColors.darkChipSelectedText
              : AppColors.lightChipSelectedText)
        : (isDark ? AppColors.darkChipText : AppColors.lightChipText);

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      side: BorderSide(color: borderColor, width: AppSizes.borderWidth),
    );

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(AppSizes.radiusPill),
            border: Border.all(color: borderColor, width: AppSizes.borderWidth),
          ),
          child: InkWell(
            customBorder: shape,
            onTap: () => onTap(value),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.minimumInteractiveDimension,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSizes.s12,
                  vertical: AppSizes.s8,
                ),
                child: Center(
                  heightFactor: 1.0,
                  child: Text(
                    label,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: textColor,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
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

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark
        ? AppColors.editorialCardDarkBackground
        : AppColors.editorialCardLightBackground;
    final cardBorder = isDark
        ? AppColors.editorialCardDarkBorder
        : AppColors.editorialCardLightBorder;
    final mutedColor = isDark
        ? AppColors.focusMutedDark
        : AppColors.focusMutedLight;
    final accentGold = isDark
        ? AppColors.onboardingLightCycleSelectedBorder
        : AppColors.focusSchulteStatLightAccent;

    return AppCard(
      flat: true,
      backgroundColor: cardBg,
      borderColor: cardBorder,
      radius: AppSizes.scale(16),
      padding: EdgeInsets.all(AppSizes.s14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: mutedColor,
              fontSize: AppSizes.font(12, min: 11, max: 13),
            ),
          ),
          AppSizes.gapH8,
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: Text(
              value,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontFamily: AppFontFamilies.body,
                color: accentGold,
                fontSize: AppSizes.font(22, min: 18, max: 24),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FocusChart extends StatelessWidget {
  const _FocusChart({required this.data});

  final StatisticsData data;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barStart = isDark
        ? AppColors.businessProgressStart
        : AppColors.foundationSkillLightProgressStart;
    final barEnd = isDark
        ? AppColors.businessProgressEnd
        : AppColors.foundationSkillLightProgressEnd;
    final trackColor = isDark
        ? AppColors.businessProgressDarkTrack
        : AppColors.skillTreeRingLightTrack;
    final labelColor = isDark
        ? AppColors.focusMutedDark
        : AppColors.focusMutedLight;
    final maxValue = data.focusHoursByBucket.fold<double>(
      0,
      (maximum, value) => math.max(maximum, value).toDouble(),
    );
    const barAreaHeight = 80.0;
    const labelAreaHeight = 20.0;
    const totalHeight = barAreaHeight + labelAreaHeight + 6.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final bucketCount = data.focusHoursByBucket.length;
        if (bucketCount == 0) {
          return const SizedBox(height: barAreaHeight);
        }

        // Twelve monthly bars fit on ordinary phone widths. Horizontal
        // scrolling is retained only for unusually narrow constraints.
        final minimumBucketWidth = AppSizes.scale(22);
        final minWidth = bucketCount * minimumBucketWidth;
        final chartWidth = math.max(constraints.maxWidth, minWidth).toDouble();

        return SizedBox(
          height: totalHeight,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const ClampingScrollPhysics(),
            child: SizedBox(
              width: chartWidth,
              height: totalHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(bucketCount, (index) {
                  final value = data.focusHoursByBucket[index];
                  final label = index < data.chartLabels.length
                      ? data.chartLabels[index]
                      : '';
                  final normalized = maxValue <= 0 ? 0.0 : value / maxValue;
                  final barHeight = value <= 0
                      ? AppSizes.scale(3)
                      : math
                            .max(AppSizes.scale(6), barAreaHeight * normalized)
                            .toDouble();
                  final accessibleLabel =
                      '$label · ${value.toStringAsFixed(1)} focus hours';

                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppSizes.scale(3),
                      ),
                      child: Tooltip(
                        message: accessibleLabel,
                        child: Semantics(
                          label: accessibleLabel,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              SizedBox(
                                height: barAreaHeight,
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: Container(
                                    width: double.infinity,
                                    height: barHeight,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.vertical(
                                        top: Radius.circular(
                                          AppSizes.radiusBar,
                                        ),
                                      ),
                                      color: value <= 0 ? trackColor : null,
                                      gradient: value > 0
                                          ? LinearGradient(
                                              begin: Alignment.bottomCenter,
                                              end: Alignment.topCenter,
                                              colors: [barStart, barEnd],
                                            )
                                          : null,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              SizedBox(
                                height: labelAreaHeight,
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: labelColor,
                                        fontSize: AppSizes.font(
                                          10.5,
                                          min: 9.5,
                                          max: 11.5,
                                        ),
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        );
      },
    );
  }
}
