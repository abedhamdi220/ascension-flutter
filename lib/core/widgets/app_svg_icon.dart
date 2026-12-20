import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:life_game/core/constants/app_sizes.dart';


class AppSvgIcon extends StatelessWidget {
  const AppSvgIcon(
    this.assetPath, {
    this.size,
    this.width,
    this.height,
    this.color,
    this.semanticsLabel,
    super.key,
  });

  final String assetPath;
  final double? size;
  final double? width;
  final double? height;
  final Color? color;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final fallbackSize = AppSizes.iconM;
    return SvgPicture.asset(
      assetPath,
      width: width ?? size ?? fallbackSize,
      height: height ?? size ?? fallbackSize,
      fit: BoxFit.contain,
      colorFilter: color == null
          ? null
          : ColorFilter.mode(color!, BlendMode.srcIn),
      semanticsLabel: semanticsLabel,
    );
  }
}
