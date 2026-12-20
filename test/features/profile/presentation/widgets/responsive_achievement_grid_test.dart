import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/features/profile/presentation/widgets/responsive_achievement_grid.dart';

import '../../../../test_helpers/screen_util_test_harness.dart';

void main() {
  for (final size in <Size>[
    const Size(320, 640),
    const Size(360, 740),
    const Size(390, 844),
    const Size(600, 900),
  ]) {
    testWidgets(
      'achievement cards do not overflow at ${size.width.toInt()}px width',
      (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          withScreenUtil(
            (context) => MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: TextScaler.linear(1.0),
                ),
                child: const _AchievementGridFixture(),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.textContaining('Achievement'), findsNWidgets(6));
      },
    );
  }

  testWidgets('achievement cards grow at large accessibility text scale', (
    tester,
  ) async {
    const size = Size(320, 640);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      withScreenUtil(
        (context) => MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: TextScaler.linear(2.0),
            ),
            child: const _AchievementGridFixture(),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(
      find.textContaining('Long achievement description'),
      findsNWidgets(6),
    );
  });
}

class _AchievementGridFixture extends StatelessWidget {
  const _AchievementGridFixture();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ResponsiveAchievementGrid(
          itemCount: 6,
          itemBuilder: (context, index) => Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.amber),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Icon(Icons.check_circle_outline),
                ),
                const Icon(Icons.emoji_events_outlined, size: 38),
                Text('Achievement ${index + 1}', textAlign: TextAlign.center),
                const Text(
                  'Long achievement description with several words that '
                  'must wrap without forcing a fixed card height.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
