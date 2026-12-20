import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';


class AppBottomSheetSafeArea extends StatelessWidget {
  const AppBottomSheetSafeArea({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final viewPaddingBottom = MediaQuery.viewPaddingOf(context).bottom;
    final paddingBottom = MediaQuery.paddingOf(context).bottom;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final systemBottom = math.max(viewPaddingBottom, paddingBottom);
    final unobscuredBottom = (systemBottom - viewInsetsBottom)
        .clamp(0.0, double.infinity)
        .toDouble();
    final bottomGap = math.max(unobscuredBottom, AppSizes.s12).toDouble();

    return MediaQuery.removePadding(
      context: context,
      removeBottom: true,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomGap),
        child: child,
      ),
    );
  }
}
