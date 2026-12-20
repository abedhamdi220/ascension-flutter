import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/domain/attention_rules.dart';
import 'package:life_game/core/enums/attention_zone_enum.dart';

void main() {
  test('uses the five exact focus boundaries', () {
    expect(AttentionRules.zoneFor(100), AttentionZoneEnum.deepFocus);
    expect(AttentionRules.zoneFor(80), AttentionZoneEnum.deepFocus);
    expect(AttentionRules.zoneFor(79.9), AttentionZoneEnum.sustained);
    expect(AttentionRules.zoneFor(60), AttentionZoneEnum.sustained);
    expect(AttentionRules.zoneFor(59.9), AttentionZoneEnum.fragmented);
    expect(AttentionRules.zoneFor(40), AttentionZoneEnum.fragmented);
    expect(AttentionRules.zoneFor(39.9), AttentionZoneEnum.popcorn);
    expect(AttentionRules.zoneFor(20), AttentionZoneEnum.popcorn);
    expect(AttentionRules.zoneFor(19.9), AttentionZoneEnum.critical);
    expect(AttentionRules.zoneFor(0), AttentionZoneEnum.critical);
  });

  test('clamps corrupt or out-of-range values safely', () {
    expect(AttentionRules.clamp(-10), 0);
    expect(AttentionRules.clamp(125), 100);
    expect(AttentionRules.clamp(double.nan), 100);
    expect(AttentionRules.displayValue(79.9), 79);
  });
}
