import 'package:life_game/core/enums/stats_period_enum.dart';

class StatisticsData {
  const StatisticsData({
    required this.period,
    required this.focusHours,
    required this.learningHours,
    required this.skillXp,
    required this.fitnessChangePercent,
    required this.businessGrowthCents,
    required this.completedGoals,
    required this.chartLabels,
    required this.focusHoursByBucket,
  });

  final StatsPeriodEnum period;
  final double focusHours;
  final double learningHours;
  final int skillXp;

  final int? fitnessChangePercent;

  final int businessGrowthCents;
  final int completedGoals;
  final List<String> chartLabels;
  final List<double> focusHoursByBucket;
}
