import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_strings.dart';

abstract final class SkillOperationFeedback {
  static void show(BuildContext context, Object error) {
    if (!context.mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(AppStrings.instance.skillOperationError(error))),
    );
  }
}
