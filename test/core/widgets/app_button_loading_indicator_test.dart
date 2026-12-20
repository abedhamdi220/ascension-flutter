import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';

void main() {
  testWidgets('renders a compact branded indicator with loading semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    const color = Color(0xFF17130D);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: AppButtonLoadingIndicator(
              color: color,
              size: 18,
            ),
          ),
        ),
      ),
    );

    final indicator = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );

    expect(indicator.color, color);
    expect(indicator.strokeCap, StrokeCap.round);
    expect(indicator.strokeWidth, 2.2);
    expect(indicator.backgroundColor, color.withValues(alpha: 0.18));
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);

    semantics.dispose();
  });
}
