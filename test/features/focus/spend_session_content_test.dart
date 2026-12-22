import 'package:flutter/foundation.dart' show ValueNotifier, VoidCallback;
import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/controllers/focus_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/features/focus/presentation/widgets/spend_session_content.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  late ValueNotifier<int> elapsedSeconds;
  late ActiveSpendSession session;

  setUp(() {
    elapsedSeconds = ValueNotifier<int>(120);
    session = ActiveSpendSession(
      id: 'spend-content-test',
      itemId: 'reading',
      itemName: 'Reading',
      lossPer10Min: 5,
      startedAt: DateTime.utc(2026, 12, 21).millisecondsSinceEpoch,
      targetSeconds: 600,
    );
  });

  tearDown(() => elapsedSeconds.dispose());

  Widget buildContent({
    bool isEnding = false,
    bool isEyeBreakVisible = false,
    bool isBusy = false,
    VoidCallback? onEndSession,
  }) {
    return withScreenUtil(
      (_) => MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SpendSessionContent(
            session: session,
            attention: 75,
            displayedAttention: 75,
            currentZoneLabel: 'Sustained',
            elapsedSeconds: elapsedSeconds,
            isLightTheme: true,
            mutedColor: Colors.black54,
            dangerColor: Colors.red,
            isEnding: isEnding,
            isEyeBreakVisible: isEyeBreakVisible,
            isBusy: isBusy,
            onEndSession: onEndSession ?? () {},
          ),
        ),
      ),
    );
  }

  testWidgets('renders the active Spend metrics and remaining time', (
    tester,
  ) async {
    await tester.pumpWidget(buildContent());

    expect(find.text('Attention'), findsOneWidget);
    expect(find.text('Sustained Focus · 75'), findsOneWidget);
    expect(find.text('08:00'), findsOneWidget);
    expect(find.text('Estimated loss at finish'), findsOneWidget);
    expect(find.text('−1'), findsOneWidget);
    expect(find.text('End session'), findsOneWidget);
  });

  testWidgets('forwards the end-session action when the button is enabled', (
    tester,
  ) async {
    var ended = false;
    await tester.pumpWidget(
      buildContent(
        onEndSession: () {
          ended = true;
        },
      ),
    );

    await tester.tap(find.text('End session'));
    expect(ended, isTrue);
  });

  testWidgets('disables the end action while an Eye Break is visible', (
    tester,
  ) async {
    var ended = false;
    await tester.pumpWidget(
      buildContent(
        isEyeBreakVisible: true,
        onEndSession: () {
          ended = true;
        },
      ),
    );

    await tester.tap(find.text('End session'));
    expect(ended, isFalse);
  });

  testWidgets('shows the loading state while ending the session', (
    tester,
  ) async {
    await tester.pumpWidget(buildContent(isEnding: true));

    expect(find.text('End session'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
