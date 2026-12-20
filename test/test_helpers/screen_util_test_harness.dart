import 'package:flutter/widgets.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:life_game/core/constants/constants.dart';

/// Builds test content under the same ScreenUtil configuration used by the app.
/// The builder is invoked after ScreenUtilInit has initialized its metrics, so
/// theme getters and AppSizes values are safe to read inside the callback.
Widget withScreenUtil(WidgetBuilder builder) {
  return ScreenUtilInit(
    designSize: const Size(Constants.designWidth, Constants.designHeight),
    minTextAdapt: true,
    builder: (context, child) => builder(context),
  );
}
