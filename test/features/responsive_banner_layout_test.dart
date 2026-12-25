import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/foundation/presentation/widgets/foundation_header.dart';
import 'package:life_game/features/foundation/presentation/widgets/foundation_summary_card.dart';
import 'package:life_game/features/plan/presentation/widgets/plan_editorial_banner.dart';
import 'package:life_game/features/plan/presentation/widgets/plan_hero.dart';

import '../test_helpers/screen_util_test_harness.dart';

void main() {
  group('responsive banner layouts', () {
    for (final configuration in <({double width, double textScale})>[
      (width: 320, textScale: 1),
      (width: 360, textScale: 1.3),
      (width: 412, textScale: 1.6),
    ]) {
      testWidgets(
        'fit ${configuration.width}dp width at ${configuration.textScale}x text',
        (tester) async {
          final viewport = Size(configuration.width, 800);
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = viewport;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            withScreenUtil(
              (_) => MediaQuery(
                data: MediaQueryData(
                  size: viewport,
                  textScaler: TextScaler.linear(configuration.textScale),
                ),
                child: MaterialApp(
                  theme: AppTheme.light,
                  home: Scaffold(
                    body: SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          PlanHero(),
                          SizedBox(height: 12),
                          PlanEditorialBanner(
                            eyebrow: 'PLAN · COMMIT · ACHIEVE',
                            title: 'Turn goals into achievements',
                            supportingLine: 'One deliberate step at a time',
                            titleMaxLines: 2,
                          ),
                          SizedBox(height: 12),
                          FoundationHeroBanner(),
                          SizedBox(height: 12),
                          FoundationSummaryCard(level: 12, progress: 0.75),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Level 12'), findsOneWidget);
          expect(find.text('75% progress'), findsOneWidget);
        },
      );
    }
  });
}
