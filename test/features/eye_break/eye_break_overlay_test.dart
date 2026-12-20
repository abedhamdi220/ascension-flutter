import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/widgets/app_focus_action_buttons.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/eye_break/presentation/screens/eye_break_overlay.dart';

void main() {
  const viewports = <Size>[
    Size(320, 480),
    Size(375, 832),
  ];

  for (final viewport in viewports) {
    for (final brightness in <Brightness>[Brightness.dark, Brightness.light]) {
      testWidgets(
        'Eye Break fits ${viewport.width.toInt()}x${viewport.height.toInt()} '
        'in ${brightness.name} mode',
        (tester) async {
          await tester.binding.setSurfaceSize(viewport);
          addTearDown(() => tester.binding.setSurfaceSize(null));

          await tester.pumpWidget(
            ScreenUtilInit(
              designSize: const Size(
                Constants.designWidth,
                Constants.designHeight,
              ),
              minTextAdapt: true,
              builder: (context, child) => MaterialApp(
                theme: brightness == Brightness.light
                    ? AppTheme.light
                    : AppTheme.dark,
                home: const EyeBreakOverlay(returnLabel: 'Storytelling'),
              ),
            ),
          );
          await tester.pump();

          expect(tester.takeException(), isNull);
          expect(find.text('Eye Rest Time!'), findsOneWidget);
          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Image &&
                  widget.image is AssetImage &&
                  (widget.image as AssetImage).assetName == AppAssets.coverEye,
            ),
            findsOneWidget,
          );
          expect(find.text('30'), findsOneWidget);
          expect(
            find.text('Timer paused · You will return to Storytelling'),
            findsOneWidget,
          );

          final ring = tester.widget<CircularProgressIndicator>(
            find.byType(CircularProgressIndicator),
          );
          // Requires Phase 08 Batch A: the ring represents remaining time.
          expect(ring.value, 1);

          final skipButton = tester.widget<AppFocusSecondaryButton>(
            find.byType(AppFocusSecondaryButton),
          );
          expect(skipButton.label, 'Skip available after 10 seconds');
          expect(skipButton.onPressed, isNull);

          final popScope = tester.widget<PopScope<bool>>(
            find.byType(PopScope<bool>),
          );
          expect(popScope.canPop, isFalse);

          // Dispose the overlay to cancel its periodic refresh timer and
          // lifecycle observer before the widget test finishes.
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );
    }
  }
}
