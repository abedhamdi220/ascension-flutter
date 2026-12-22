import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/attention_bar.dart';
import 'package:life_game/features/focus/presentation/screens/focus_sheets.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  testWidgets('legacy focus_sheets import preserves shared widget exports', (
    tester,
  ) async {
    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FocusSheetHandle(),
                FocusSheetTitle(
                  title: 'Focus session',
                  subtitle: 'Keep your attention intentional.',
                ),
                FocusZoneBar(value: 72),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Focus session'), findsOneWidget);
    expect(find.text('Keep your attention intentional.'), findsOneWidget);
    expect(find.byType(AttentionBar), findsOneWidget);
  });
}
