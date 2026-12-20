import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:life_game/app/navigation/main_shell_route_observer.dart';

void main() {
  testWidgets('system back pops nested routes before leaving the shell', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();

    await tester.pumpWidget(
      MaterialApp(
        home: _NestedNavigatorHarness(navigatorKey: navigatorKey),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Home tab'), findsOneWidget);

    await tester.tap(find.text('Open profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile page'), findsOneWidget);

    await tester.tap(find.text('Open achievements'));
    await tester.pumpAndSettle();
    expect(find.text('Achievements page'), findsOneWidget);

    // Simulates Android's platform back dispatch. The nested route must be
    // popped while the root MaterialApp route remains mounted.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Profile page'), findsOneWidget);
    expect(find.text('Home tab'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Home tab'), findsOneWidget);
    expect(find.text('Profile page'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class _NestedNavigatorHarness extends StatefulWidget {
  const _NestedNavigatorHarness({required this.navigatorKey});

  final GlobalKey<NavigatorState> navigatorKey;

  @override
  State<_NestedNavigatorHarness> createState() =>
      _NestedNavigatorHarnessState();
}

class _NestedNavigatorHarnessState extends State<_NestedNavigatorHarness> {
  late final MainShellRouteObserver _observer = MainShellRouteObserver(
    onRouteStateChanged: (_, _) {},
  );

  Widget _homePage(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Home tab'),
          FilledButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                settings: const RouteSettings(name: '/profile'),
                builder: _profilePage,
              ),
            ),
            child: const Text('Open profile'),
          ),
        ],
      ),
    ),
  );

  Widget _profilePage(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Profile page'),
          FilledButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                settings: const RouteSettings(name: '/achievements'),
                builder: (_) => _achievementsPage(),
              ),
            ),
            child: const Text('Open achievements'),
          ),
        ],
      ),
    ),
  );

  Widget _achievementsPage() => const Scaffold(
    body: Center(child: Text('Achievements page')),
  );

  void _handleNestedBack() {
    final navigator = widget.navigatorKey.currentState;
    if (navigator == null) return;
    unawaited(navigator.maybePop<void>().then<void>((_) {}));
  }

  @override
  Widget build(BuildContext context) {
    return NavigatorPopHandler<void>(
      onPopWithResult: (_) => _handleNestedBack(),
      child: Navigator(
        key: widget.navigatorKey,
        observers: [_observer],
        onGenerateRoute: (settings) => MaterialPageRoute<void>(
          settings: settings,
          builder: _homePage,
        ),
      ),
    );
  }
}
