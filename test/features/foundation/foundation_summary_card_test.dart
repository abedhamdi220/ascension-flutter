import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/foundation/presentation/widgets/foundation_summary_card.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  group('FoundationSummaryCard', () {
    testWidgets('clamps progress above one to 100 percent', (tester) async {
      await tester.pumpWidget(
        withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(
              body: FoundationSummaryCard(level: 7, progress: 1.5),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Level 7'), findsOneWidget);
      expect(find.text('100% progress'), findsOneWidget);
    });

    testWidgets('treats non-finite progress as zero', (tester) async {
      await tester.pumpWidget(
        withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.dark,
            home: const Scaffold(
              body: FoundationSummaryCard(level: 2, progress: double.nan),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Level 2'), findsOneWidget);
      expect(find.text('0% progress'), findsOneWidget);
    });
  });
}
