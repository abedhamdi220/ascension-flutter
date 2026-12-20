import 'package:life_game/core/domain/day_tier_rules.dart';
import 'package:life_game/core/enums/attention_zone_enum.dart';


class DailyReportData {
  const DailyReportData({
    required this.dayKey,
    required this.totalCharacterXp,
    required this.rank,
    required this.attention,
    required this.attentionZone,
    required this.foundationCharacterXp,
    required this.professionCharacterXp,
    required this.newCustomers,
    required this.salesCents,
    required this.completedGoalNames,
    this.heartSkillXp = 0,
  });

  final String dayKey;
  final int totalCharacterXp;
  final DayTierProgress rank;
  final double attention;
  final AttentionZoneEnum attentionZone;
  final int foundationCharacterXp;
  final int professionCharacterXp;
  final int newCustomers;
  final int salesCents;
  final List<String> completedGoalNames;
  final int heartSkillXp;

  int get completedGoals => completedGoalNames.length;
}
