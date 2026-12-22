import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/widgets/app_bottom_sheet_safe_area.dart';

import '../../test_helpers/screen_util_test_harness.dart';

void main() {
  testWidgets('keeps sheet actions above Android system navigation inset', (
    tester,
  ) async {
    const size = Size(400, 800);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      withScreenUtil(
        (context) => MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: size,
              padding: EdgeInsets.only(bottom: 24),
              viewPadding: EdgeInsets.only(bottom: 24),
            ),
            child: const Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: AppBottomSheetSafeArea(
                  child: SafeArea(
                    top: false,
                    child: SizedBox(key: ValueKey('sheet-action'), height: 48),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final actionRect = tester.getRect(
      find.byKey(const ValueKey('sheet-action')),
    );
    expect(actionRect.bottom, lessThanOrEqualTo(size.height - 24));
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps a minimum gap when the device has no bottom inset', (
    tester,
  ) async {
    const size = Size(400, 800);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      withScreenUtil(
        (context) => MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: size),
            child: const Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: AppBottomSheetSafeArea(
                  child: SafeArea(
                    top: false,
                    child: SizedBox(key: ValueKey('sheet-action'), height: 48),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final actionRect = tester.getRect(
      find.byKey(const ValueKey('sheet-action')),
    );
    expect(actionRect.bottom, lessThanOrEqualTo(size.height - 12));
    expect(tester.takeException(), isNull);
  });
}
