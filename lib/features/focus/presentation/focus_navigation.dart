import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/widgets/app_bottom_sheet_safe_area.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:life_game/features/focus/presentation/recover_navigation.dart';
import 'package:life_game/features/focus/presentation/screens/spend_session_screen.dart';
import 'package:life_game/features/focus/presentation/screens/spend_sheet.dart';

abstract final class FocusNavigation {
  static Future<void> openSpend(
    BuildContext context, {
    VoidCallback? onPresented,
  }) async {
    final controller = context.read<FocusController>();
    if (controller.activeSpendSession != null) {
      await _openSpendSession(context, onPresented: onPresented);
      return;
    }

    final sheet = showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: false,
      showDragHandle: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => const AppBottomSheetSafeArea(child: SpendSheet()),
    );
    onPresented?.call();
    final started = await sheet;
    if (!context.mounted || started != true) return;
    await _openSpendSession(context);
  }

  static Future<void> _openSpendSession(
    BuildContext context, {
    VoidCallback? onPresented,
  }) async {
    final route = Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/spend-session'),
        builder: (_) => const SpendSessionScreen(),
      ),
    );
    onPresented?.call();
    await route;
  }

  static Future<void> openRecover(
    BuildContext context, {
    VoidCallback? onPresented,
  }) => RecoverNavigation.open(context, onPresented: onPresented);
}
