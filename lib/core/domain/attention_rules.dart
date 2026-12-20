import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/enums/attention_zone_enum.dart';

abstract final class AttentionRules {
  static const double deepFocusMin = 80;
  static const double sustainedMin = 60;
  static const double fragmentedMin = 40;
  static const double popcornMin = 20;

  static double clamp(double value) {
    if (!value.isFinite) return EconomyConfig.initialAttention;
    return value
        .clamp(EconomyConfig.minAttention, EconomyConfig.maxAttention)
        .toDouble();
  }

  static int displayValue(double value) => clamp(value).floor();

  static AttentionZoneEnum zoneFor(double rawAttention) {
    final value = clamp(rawAttention);
    if (value >= deepFocusMin) return AttentionZoneEnum.deepFocus;
    if (value >= sustainedMin) return AttentionZoneEnum.sustained;
    if (value >= fragmentedMin) return AttentionZoneEnum.fragmented;
    if (value >= popcornMin) return AttentionZoneEnum.popcorn;
    return AttentionZoneEnum.critical;
  }
}
