import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/features/splash/presentation/screens/splash_screen.dart';

void main() {
  testWidgets('calls onReady after the configured delay', (tester) async {
    var readyCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(
          delay: const Duration(milliseconds: 250),
          onReady: () => readyCount++,
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 249));
    expect(readyCount, 0);

    await tester.pump(const Duration(milliseconds: 1));
    expect(readyCount, 1);
  });

  testWidgets('cancels the readiness callback when disposed', (tester) async {
    var wasCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(
          delay: const Duration(milliseconds: 250),
          onReady: () => wasCalled = true,
        ),
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    await tester.pump(const Duration(milliseconds: 300));

    expect(wasCalled, isFalse);
  });
}
