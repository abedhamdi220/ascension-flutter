import 'package:material_ui/material_ui.dart';

/// Decision dialog shown when a Spend session reaches its target duration.
///
/// Returns `false` when the user chooses to resume, `true` when the user
/// chooses to end the session, and `null` when the dialog is dismissed.
/// Session validation and the resulting actions remain in SpendSessionScreen.
class SpendTargetReachedDialog extends StatelessWidget {
  const SpendTargetReachedDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Spend timer finished'),
      content: const Text(
        'Target duration reached. End the session now to record attention loss, or resume to continue.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Resume'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('End session'),
        ),
      ],
    );
  }
}
