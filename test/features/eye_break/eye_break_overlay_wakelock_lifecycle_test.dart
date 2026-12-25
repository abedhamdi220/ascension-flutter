import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/services/overlay_queue.dart';
import 'package:life_game/core/services/wakelock_service.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/eye_break/presentation/screens/eye_break_overlay.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  testWidgets(
    'Eye Break releases wakelock in background and reacquires on resume',
    (tester) async {
      final queue = OverlayQueue();
      var enableCalls = 0;
      var disableCalls = 0;
      final wakelock = WakelockService(
        enable: () async {
          enableCalls++;
        },
        disable: () async {
          disableCalls++;
        },
      );
      late BuildContext homeContext;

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
        wakelockService: wakelock,
      );
      await tester.pump();
      expect(wakelock.activeOwnerCount, 1);
      expect(enableCalls, 1);
      expect(disableCalls, 0);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(wakelock.activeOwnerCount, 0);
      expect(disableCalls, 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(wakelock.activeOwnerCount, 1);
      expect(enableCalls, 2);

      Navigator.of(homeContext, rootNavigator: true).pop(false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(await overlayResult, isFalse);
      expect(wakelock.activeOwnerCount, 0);
      expect(disableCalls, 2);

      queue.dispose();
    },
  );
}
