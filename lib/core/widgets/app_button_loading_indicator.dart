import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_strings.dart';


class AppButtonLoadingIndicator extends StatelessWidget {
  const AppButtonLoadingIndicator({
    required this.color,
    this.size = 18,
    this.strokeWidth = 2.2,
    super.key,
  });

  final Color color;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppStrings.instance.async_loading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: size,
          child: CircularProgressIndicator(
            strokeWidth: strokeWidth,
            strokeCap: StrokeCap.round,
            color: color,
            backgroundColor: color.withValues(alpha: 0.18),
          ),
        ),
      ),
    );
  }
}
