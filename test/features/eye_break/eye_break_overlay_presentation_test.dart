import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/services/overlay_queue.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/eye_break/presentation/screens/eye_break_overlay.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  testWidgets(
    'presentation callback runs only after the overlay gets its first frame',
    (tester) async {
      final queue = OverlayQueue();
      late BuildContext homeContext;
      var presentedCount = 0;

      await tester.pumpWidget(
        withScreenUtil(
          (_) => Provider<OverlayQueue>.value(
            value: queue,
            child: MaterialApp(
              theme: AppTheme.light,
              home: Builder(
                builder: (context) {
                  homeContext = context;
                  return const SizedBox.expand();
                },
              ),
            ),
          ),
        ),
      );

      final overlayResult = EyeBreakOverlay.show(
        homeContext,
        returnLabel: 'your session',
        onPresented: () => presentedCount++,
      );

      expect(presentedCount, 0);
      await tester.pump();
      expect(presentedCount, 1);

      Navigator.of(homeContext, rootNavigator: true).pop(false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(await overlayResult, isFalse);
      expect(presentedCount, 1);
      queue.dispose();
    },
  );

  testWidgets('failed overlay queue never reports the overlay as presented', (
    tester,
  ) async {
    final queue = OverlayQueue()..dispose();
    late BuildContext homeContext;
    var presentedCount = 0;

    await tester.pumpWidget(
      withScreenUtil(
        (_) => Provider<OverlayQueue>.value(
          value: queue,
          child: MaterialApp(
            theme: AppTheme.light,
            home: Builder(
              builder: (context) {
                homeContext = context;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      ),
    );

    await expectLater(
      EyeBreakOverlay.show(
        homeContext,
        returnLabel: 'your session',
        onPresented: () => presentedCount++,
      ),
      throwsA(isA<StateError>()),
    );
    expect(presentedCount, 0);
  });
}
