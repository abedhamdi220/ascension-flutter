import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/screens/focus_sheets.dart';
import 'package:life_game/features/focus/presentation/widgets/recover_sheet_widgets.dart';
import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  group('ActiveChessBanner', () {
    testWidgets('shows the supplied session label and elapsed time', (
      tester,
    ) async {
      await tester.pumpWidget(
        withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: ActiveChessBanner(
                displayLabel: 'Chess · Play',
                elapsedSeconds: 125,
                onFinish: () {},
                onDiscard: () {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Chess · Play · 02:05'), findsOneWidget);
      expect(find.text('Discard'), findsOneWidget);
      expect(find.text('Finish & Log'), findsOneWidget);
    });

    testWidgets('forwards discard and finish actions', (tester) async {
      var discardCalled = false;
      var finishCalled = false;

      await tester.pumpWidget(
        withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: ActiveChessBanner(
                displayLabel: 'Chess · Training',
                elapsedSeconds: 65,
                onFinish: () => finishCalled = true,
                onDiscard: () => discardCalled = true,
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Discard'));
      expect(discardCalled, isTrue);
      expect(finishCalled, isFalse);

      await tester.tap(find.text('Finish & Log'));
      expect(finishCalled, isTrue);
    });
  });

  group('RecoverProgressRow', () {
    testWidgets('shows elapsed and threshold values with a proportional bar', (
      tester,
    ) async {
      await tester.pumpWidget(
        withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(
              body: RecoverProgressRow(
                label: 'Brain games',
                currentSeconds: 30,
                thresholdSeconds: 60,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Brain games'), findsOneWidget);
      expect(find.text('00:30 / 01:00'), findsOneWidget);
      final progress = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(progress.value, 0.5);
    });

    testWidgets('clamps progress at the threshold and handles zero threshold', (
      tester,
    ) async {
      Widget buildRow({required int current, required int threshold}) {
        return withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: RecoverProgressRow(
                label: 'Chess',
                currentSeconds: current,
                thresholdSeconds: threshold,
              ),
            ),
          ),
        );
      }

      await tester.pumpWidget(buildRow(current: 90, threshold: 60));
      var progress = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(progress.value, 1.0);

      await tester.pumpWidget(buildRow(current: 90, threshold: 0));
      progress = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(progress.value, 0.0);
    });
  });

  group('RecoverOptionTile', () {
    testWidgets('renders content and forwards taps', (tester) async {
      var tapped = false;

      await tester.pumpWidget(
        withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: RecoverOptionTile(
                title: 'Schulte table',
                subtitle: 'Counts toward recovery progress',
                icon: Icons.grid_view_rounded,
                onTap: () => tapped = true,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Schulte table'), findsOneWidget);
      expect(find.text('Counts toward recovery progress'), findsOneWidget);
      await tester.tap(find.text('Schulte table'));
      expect(tapped, isTrue);
    });
  });

  testWidgets('FocusPanel remains available from the existing shared import', (
    tester,
  ) async {
    var tapped = false;

    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: FocusPanel(
              onTap: () => tapped = true,
              child: const Text('Shared focus panel'),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Shared focus panel'), findsOneWidget);
    await tester.tap(find.text('Shared focus panel'));
    expect(tapped, isTrue);
  });
  testWidgets('FocusZoneBar remains available from focus_sheets.dart', (
    tester,
  ) async {
    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: FocusZoneBar(value: 55)),
        ),
      ),
    );

    expect(find.byType(FocusZoneBar), findsOneWidget);
  });

}
