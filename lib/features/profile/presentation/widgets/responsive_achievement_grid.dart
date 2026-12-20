import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/constants/app_sizes.dart';

/// Lays out achievement cards without imposing a fixed row height.
///
/// A fixed-aspect-ratio GridView can overflow its card's Column when the device
/// is narrow or the user increases the system text scale. A Wrap keeps the V11.4
/// two-column layout at normal sizes, switches to one column on compact or
/// accessibility-sized layouts, and lets each card grow to its content height.
class ResponsiveAchievementGrid extends StatelessWidget {
  const ResponsiveAchievementGrid({
    required this.itemCount,
    required this.itemBuilder,
    super.key,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final useSingleColumn = width < 300 || textScale >= 1.35;
        final columnCount = useSingleColumn ? 1 : 2;
        final spacing = AppSizes.s8;
        final itemWidth =
            (width - spacing * (columnCount - 1)) / columnCount;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: List<Widget>.generate(itemCount, (index) {
            return SizedBox(
              width: itemWidth,
              child: itemBuilder(context, index),
            );
          }, growable: false),
        );
      },
    );
  }
}
