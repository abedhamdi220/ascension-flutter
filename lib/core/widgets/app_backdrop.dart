import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/theme/app_theme.dart';

class AppBackdrop extends StatelessWidget {
  const AppBackdrop({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final highlight = Color.lerp(palette.background, palette.primary, 0.14)!;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.background,
        gradient: RadialGradient(
          center: Alignment.topCenter,
          radius: 1.35,
          colors: [highlight, palette.background],
          stops: const [0, 0.62],
        ),
      ),
      child: SizedBox.expand(child: child),
    );
  }
}
