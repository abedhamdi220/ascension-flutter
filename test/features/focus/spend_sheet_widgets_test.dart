import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/models/spend_item_model.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/widgets/spend_sheet_widgets.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  final readingActivity = SpendItemModel(
    id: 'reading',
    name: 'Reading',
    lossPer10Min: 5,
    archived: false,
    order: 0,
  );
  final codingActivity = SpendItemModel(
    id: 'coding',
    name: 'Coding',
    lossPer10Min: 3,
    archived: false,
    order: 1,
  );

  group('SpendActivitySelector', () {
    testWidgets(
      'renders activities and forwards selection, deletion, and add',
      (tester) async {
        SpendItemModel? selectedActivity;
        SpendItemModel? deletedActivity;
        var addRequested = false;

        await tester.pumpWidget(
          withScreenUtil(
            (_) => MaterialApp(
              theme: AppTheme.light,
              home: Scaffold(
                body: SpendActivitySelector(
                  activities: [readingActivity, codingActivity],
                  selectedId: readingActivity.id,
                  deletingId: null,
                  onActivitySelected: (item) => selectedActivity = item,
                  onActivityDelete: (item) => deletedActivity = item,
                  onAddActivity: () => addRequested = true,
                ),
              ),
            ),
          ),
        );

        expect(find.text('Reading · loss 5% per 10 min'), findsOneWidget);
        expect(find.text('Coding · loss 3% per 10 min'), findsOneWidget);

        await tester.tap(find.text('Coding · loss 3% per 10 min'));
        expect(selectedActivity?.id, codingActivity.id);

        await tester.tap(find.byIcon(Icons.close_rounded).first);
        expect(deletedActivity?.id, readingActivity.id);

        await tester.tap(find.text('Add activity'));
        expect(addRequested, isTrue);
      },
    );

    testWidgets('shows the empty-state message when there are no activities', (
      tester,
    ) async {
      await tester.pumpWidget(
        withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: SpendActivitySelector(
                activities: const [],
                selectedId: null,
                deletingId: null,
                onActivitySelected: (_) {},
                onActivityDelete: (_) {},
                onAddActivity: () {},
              ),
            ),
          ),
        ),
      );

      expect(
        find.text(
          'No active activities yet. Add one to start a Spend session.',
        ),
        findsOneWidget,
      );
      expect(find.text('Add activity'), findsOneWidget);
    });

    testWidgets('shows a progress indicator for the activity being deleted', (
      tester,
    ) async {
      await tester.pumpWidget(
        withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: SpendActivitySelector(
                activities: [readingActivity],
                selectedId: readingActivity.id,
                deletingId: readingActivity.id,
                onActivitySelected: (_) {},
                onActivityDelete: (_) {},
                onAddActivity: () {},
              ),
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });

  group('SpendDurationSelector', () {
    testWidgets('forwards preset and custom-duration interactions', (
      tester,
    ) async {
      final controller = TextEditingController(text: '45');
      addTearDown(controller.dispose);
      int? selectedPreset;
      var customSelected = false;
      var customValueChanged = false;

      Widget buildSelector({required bool customDuration}) {
        return withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: SpendDurationSelector(
                customDuration: customDuration,
                selectedMinutes: 30,
                customMinutesController: controller,
                onPresetSelected: (minutes) => selectedPreset = minutes,
                onCustomSelected: () => customSelected = true,
                onCustomMinutesChanged: () => customValueChanged = true,
              ),
            ),
          ),
        );
      }

      await tester.pumpWidget(buildSelector(customDuration: false));
      expect(find.text('10 min'), findsOneWidget);
      expect(find.text('20 min'), findsOneWidget);
      expect(find.text('30 min'), findsOneWidget);
      expect(find.text('60 min'), findsOneWidget);

      await tester.tap(find.text('20 min'));
      expect(selectedPreset, 20);

      await tester.tap(find.text('Custom'));
      expect(customSelected, isTrue);

      await tester.pumpWidget(buildSelector(customDuration: true));
      expect(find.byType(TextField), findsOneWidget);
      expect(controller.text, '45');

      await tester.enterText(find.byType(TextField), '75');
      expect(controller.text, '75');
      expect(customValueChanged, isTrue);
    });
  });

  testWidgets('SpendAttentionSummary displays the supplied preview values', (
    tester,
  ) async {
    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SpendAttentionSummary(
              currentAttention: 73,
              estimatedAfter: 58,
              durationMinutes: 30,
              lossPer10Min: 5,
              loss: 15,
              lossLabel: '15',
            ),
          ),
        ),
      ),
    );

    expect(find.text('Attention after session'), findsOneWidget);
    expect(find.text('73'), findsOneWidget);
    expect(find.text('58'), findsOneWidget);
    expect(find.text('30 min × 5% per 10 min = −15'), findsOneWidget);
  });
}
