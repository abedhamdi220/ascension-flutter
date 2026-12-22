import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/widgets/attention_bar.dart';

class FocusZoneBar extends StatelessWidget {
  const FocusZoneBar({required this.value, super.key});

  final double value;

  @override
  Widget build(BuildContext context) => AttentionBar(
    value: value,
    barHeight: AppSizes.s8,
    segmentGap: AppSizes.scale(3),
    segmentRadius: AppSizes.radiusPill,
    markerHeight: AppSizes.scale(18),
    markerWidth: AppSizes.scale(3),
    markerTop: 0,
    markerRadius: AppSizes.scale(2),
  );
}

