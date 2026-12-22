import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:life_game/core/enums/attention_zone_enum.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/features/focus/presentation/widgets/focus_zone_bar.dart';
import 'package:life_game/features/focus/presentation/widgets/recover_result_widgets.dart';
import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  group('Recover result labels', () {
    test('formats known game titles and preserves custom titles', () {
      expect(recoverResultTitleForGame('Schulte table'), 'Schulte result');
      expect(recoverResultTitleForGame('STROOP EFFECT'), 'Stroop result');
      expect(recoverResultTitleForGame('Chess'), 'Chess result');
    });

    test('maps every attention zone to its presentation label', () {
      expect(
        recoverResultZoneLabel(AttentionZoneEnum.deepFocus),
        'Deep Focus',
      );
      expect(
        recoverResultZoneLabel(AttentionZoneEnum.sustained),
        'Sustained Focus',
      );
      expect(
        recoverResultZoneLabel(AttentionZoneEnum.fragmented),
        'Fragmented',
      );
      expect(recoverResultZoneLabel(AttentionZoneEnum.popcorn), 'Popcorn');
      expect(recoverResultZoneLabel(AttentionZoneEnum.critical), 'Critical');
    });
  });

  testWidgets('time summary shows primary and optional secondary metrics', (
    tester,
  ) async {
    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: RecoverResultTimeSummary(
              value: '01:25',
              label: 'TIME',
              secondaryLabel: 'Best',
              secondaryValue: '01:12',
            ),
          ),
        ),
      ),
    );

    expect(find.text('TIME'), findsOneWidget);
    expect(find.text('01:25'), findsOneWidget);
    expect(find.text('Best · 01:12'), findsOneWidget);
  });

  testWidgets('time summary omits the secondary metric when absent', (
    tester,
  ) async {
    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: RecoverResultTimeSummary(value: '00:42'),
          ),
        ),
      ),
    );

    expect(find.text('00:42'), findsOneWidget);
    expect(find.textContaining('Best ·'), findsNothing);
  });

  testWidgets('metric card renders value, label and optional suffix', (
    tester,
  ) async {
    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: RecoverResultMetricCard(
              label: 'Performance score',
              value: '84',
              valueColor: AppTheme.light.colorScheme.secondary,
              suffix: '/ 100',
            ),
          ),
        ),
      ),
    );

    expect(find.text('Performance score'), findsOneWidget);
    expect(find.text('84'), findsOneWidget);
    expect(find.text('/ 100'), findsOneWidget);
  });

  testWidgets('attention card renders the shared zone bar and values', (
    tester,
  ) async {
    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: RecoverResultAttentionCard(
              beforeAttention: 42.8,
              afterAttention: 68.4,
              zoneLabel: 'Sustained Focus',
              zoneColor: Color(0xFF2E9D70),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(FocusZoneBar), findsOneWidget);
    expect(find.text('42 ← 68 · Sustained Focus'), findsOneWidget);
  });

  testWidgets('disclaimer keeps the same non-medical wording', (tester) async {
    await tester.pumpWidget(
      withScreenUtil(
        (_) => MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: RecoverResultDisclaimer()),
        ),
      ),
    );

    expect(
      find.text(
        'An interactive indicator for personal performance tracking, '
        'not a medical measure of focus.',
      ),
      findsOneWidget,
    );
  });
}
