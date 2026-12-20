import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/widgets/app_bottom_sheet_safe_area.dart';
import 'package:life_game/features/focus/presentation/screens/recover_sheet.dart';
import 'package:life_game/features/focus/presentation/screens/schulte_screen.dart';
import 'package:life_game/features/focus/presentation/screens/stroop_screen.dart';

abstract final class RecoverNavigation {
  static Future<void> open(
    BuildContext context, {
    VoidCallback? onPresented,
  }) async {
    final sheet = showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: false,
      showDragHandle: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => const AppBottomSheetSafeArea(child: RecoverSheet()),
    );
    onPresented?.call();
    final game = await sheet;
    if (!context.mounted || game == null) return;

    final route = game == 'schulte'
        ? MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/schulte'),
            builder: (_) => const SchulteScreen(),
          )
        : MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/stroop'),
            builder: (_) => const StroopScreen(),
          );
    await Navigator.of(context).push<void>(route);
  }
}
