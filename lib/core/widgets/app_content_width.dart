import 'package:flutter/widgets.dart';


class AppContentWidth extends StatelessWidget {
  const AppContentWidth({required this.child, this.maxWidth = 560, super.key});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final width = availableWidth.isFinite
            ? availableWidth.clamp(0.0, maxWidth).toDouble()
            : maxWidth;
        final height = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : null;

        return Center(
          child: SizedBox(width: width, height: height, child: child),
        );
      },
    );
  }
}
