import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_card.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  group('V11.4 touch target minimums', () {
    testWidgets('shared interactive dimension is at least 48 logical pixels', (
      tester,
    ) async {
      await tester.pumpWidget(
        withScreenUtil((context) => const MaterialApp(home: SizedBox.shrink())),
      );

      expect(AppSizes.minimumInteractiveDimension, 48);
      expect(AppSizes.buttonHeight, greaterThanOrEqualTo(48));
      expect(AppSizes.bottomNavHeight, greaterThanOrEqualTo(48));
    });

    testWidgets(
      'AppBar icon buttons keep a 48x48 minimum target in both themes',
      (tester) async {
        await tester.pumpWidget(
          withScreenUtil(
            (context) => const MaterialApp(home: SizedBox.shrink()),
          ),
        );

        final darkMinimum = AppTheme.dark.iconButtonTheme.style?.minimumSize
            ?.resolve(<WidgetState>{});
        final lightMinimum = AppTheme.light.iconButtonTheme.style?.minimumSize
            ?.resolve(<WidgetState>{});

        expect(darkMinimum, const Size(48, 48));
        expect(lightMinimum, const Size(48, 48));
      },
    );

    testWidgets(
      'AppBar status icons follow the palette; Android navigation is native-managed',
      (tester) async {
        await tester.pumpWidget(
          withScreenUtil(
            (context) => MaterialApp(
              theme: AppTheme.light,
              home: const Scaffold(body: SizedBox.shrink()),
            ),
          ),
        );

        expect(
          AppTheme
              .light
              .appBarTheme
              .systemOverlayStyle
              ?.statusBarIconBrightness,
          Brightness.dark,
        );
        expect(
          AppTheme
              .light
              .appBarTheme
              .systemOverlayStyle
              ?.systemNavigationBarIconBrightness,
          isNull,
        );
        expect(
          AppTheme
              .light
              .appBarTheme
              .systemOverlayStyle
              ?.systemNavigationBarContrastEnforced,
          isNull,
        );

        expect(
          AppTheme.dark.appBarTheme.systemOverlayStyle?.statusBarIconBrightness,
          Brightness.light,
        );
        expect(
          AppTheme
              .dark
              .appBarTheme
              .systemOverlayStyle
              ?.systemNavigationBarIconBrightness,
          isNull,
        );
        expect(
          AppTheme
              .dark
              .appBarTheme
              .systemOverlayStyle
              ?.systemNavigationBarContrastEnforced,
          isNull,
        );
      },
    );

    testWidgets('interactive AppCard keeps a 48px minimum tap height', (
      tester,
    ) async {
      await tester.pumpWidget(
        withScreenUtil(
          (context) => MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Center(
                child: AppCard(
                  padding: EdgeInsets.zero,
                  onTap: () {},
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );

      expect(
        tester.getSize(find.byType(InkWell)).height,
        greaterThanOrEqualTo(AppSizes.minimumInteractiveDimension),
      );
    });
  });
}
