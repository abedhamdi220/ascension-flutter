import 'dart:async';

import 'dart:ui' show Offset;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/features/focus/presentation/widgets/spend_target_reached_dialog.dart';

void main() {
  Future<Completer<bool?>> openDialog(WidgetTester tester) async {
    final result = Completer<bool?>();

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                final choice = await showDialog<bool>(
                  context: context,
                  useRootNavigator: false,
                  builder: (_) => const SpendTargetReachedDialog(),
                );
                result.complete(choice);
              },
              child: const Text('Open target dialog'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open target dialog'));
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('shows the target reached message and both choices', (
    tester,
  ) async {
    await openDialog(tester);

    expect(find.text('Spend timer finished'), findsOneWidget);
    expect(
      find.text(
        'Target duration reached. End the session now to record attention loss, or resume to continue.',
      ),
      findsOneWidget,
    );
    expect(find.text('Resume'), findsOneWidget);
    expect(find.text('End session'), findsOneWidget);
  });

  testWidgets('returns false when the user chooses Resume', (tester) async {
    final result = await openDialog(tester);

    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();

    expect(await result.future, isFalse);
  });

  testWidgets('returns true when the user chooses End session', (tester) async {
    final result = await openDialog(tester);

    await tester.tap(find.text('End session'));
    await tester.pumpAndSettle();

    expect(await result.future, isTrue);
  });

  testWidgets('returns null when the dialog is dismissed', (tester) async {
    final result = await openDialog(tester);

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(await result.future, isNull);
  });
}
