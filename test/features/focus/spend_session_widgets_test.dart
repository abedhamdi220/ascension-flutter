import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/widgets/spend_session_widgets.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  group('SpendTimerRing', () {
    testWidgets('shows remaining time and updates when elapsed time changes', (
      tester,
    ) async {
      final elapsedSeconds = ValueNotifier<int>(600);
      addTearDown(elapsedSeconds.dispose);

      await tester.pumpWidget(
        withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Center(
                child: SpendTimerRing(
                  elapsedSeconds: elapsedSeconds,
                  targetSeconds: 1800,
                  ringSize: 220,
                  isLightTheme: true,
                  mutedColor: AppColors.focusMutedLight,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('20:00'), findsOneWidget);
      expect(find.text('left of 30:00'), findsOneWidget);

      elapsedSeconds.value = 1200;
      await tester.pump();

      expect(find.text('10:00'), findsOneWidget);
      expect(find.text('left of 30:00'), findsOneWidget);
    });

    testWidgets('shows overtime after the target has elapsed', (tester) async {
      final elapsedSeconds = ValueNotifier<int>(1900);
      addTearDown(elapsedSeconds.dispose);

      await tester.pumpWidget(
        withScreenUtil(
          (_) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Center(
                child: SpendTimerRing(
                  elapsedSeconds: elapsedSeconds,
                  targetSeconds: 1800,
                  ringSize: 220,
                  isLightTheme: true,
                  mutedColor: AppColors.focusMutedLight,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('+01:40'), findsOneWidget);
      expect(find.text('overtime · 30:00'), findsOneWidget);
    });
  });

  testWidgets('SpendEstimatedLoss recalculates as elapsed time changes', (
    tester,
  ) async {
    final elapsedSeconds = ValueNotifier<int>(1200);
    addTearDown(elapsedSeconds.dispose);

    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SpendEstimatedLoss(
              elapsedSeconds: elapsedSeconds,
              lossPer10Min: 5,
              dangerColor: AppColors.focusDangerLight,
            ),
          ),
        ),
      ),
    );

    expect(find.text('−10'), findsOneWidget);

    elapsedSeconds.value = 1800;
    await tester.pump();

    expect(find.text('−15'), findsOneWidget);
  });

  testWidgets('SpendAttentionBar builds with the app palette', (tester) async {
    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: SpendAttentionBar(value: 75)),
        ),
      ),
    );

    expect(find.byType(SpendAttentionBar), findsOneWidget);
  });
}
