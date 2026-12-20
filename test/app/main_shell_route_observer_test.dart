import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/app/navigation/main_shell_route_observer.dart';

void main() {
  group('MainShellRouteObserver', () {
    test('keeps navigation on for detail routes and hides it for sessions', () {
      final states = <(bool, bool)>[];
      final observer = MainShellRouteObserver(
        onRouteStateChanged: (hasSubroute, shouldHideNavigation) {
          states.add((hasSubroute, shouldHideNavigation));
        },
      );
      final root = MaterialPageRoute<void>(
        builder: (_) => const SizedBox.shrink(),
      );
      final profile = MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/profile'),
        builder: (_) => const SizedBox.shrink(),
      );
      final session = MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/skill-session'),
        builder: (_) => const SizedBox.shrink(),
      );

      observer.didPush(root, null);
      expect(states.last, (false, false));

      observer.didPush(profile, root);
      expect(states.last, (true, false));

      observer.didPush(session, profile);
      expect(states.last, (true, true));

      observer.didPop(session, profile);
      expect(states.last, (true, false));

      observer.didPop(profile, root);
      expect(states.last, (false, false));
    });

    test('keeps the bar hidden while popup routes are present', () {
      final states = <(bool, bool)>[];
      final observer = MainShellRouteObserver(
        onRouteStateChanged: (hasSubroute, shouldHideNavigation) {
          states.add((hasSubroute, shouldHideNavigation));
        },
      );
      final root = MaterialPageRoute<void>(
        builder: (_) => const SizedBox.shrink(),
      );
      final popup = _TestPopupRoute();

      observer.didPush(root, null);
      observer.didPush(popup, root);
      expect(states.last, (false, true));

      observer.didPop(popup, root);
      expect(states.last, (false, false));
    });

    test('clears hidden-route state when a session route is removed', () {
      final states = <(bool, bool)>[];
      final observer = MainShellRouteObserver(
        onRouteStateChanged: (hasSubroute, shouldHideNavigation) {
          states.add((hasSubroute, shouldHideNavigation));
        },
      );
      final root = MaterialPageRoute<void>(
        builder: (_) => const SizedBox.shrink(),
      );
      final session = MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/skill-session'),
        builder: (_) => const SizedBox.shrink(),
      );

      observer.didPush(root, null);
      observer.didPush(session, root);
      expect(states.last, (true, true));

      observer.didRemove(session, root);
      expect(states.last, (false, false));
    });

    test('replaces removed routes without retaining stale session state', () {
      final states = <(bool, bool)>[];
      final observer = MainShellRouteObserver(
        onRouteStateChanged: (hasSubroute, shouldHideNavigation) {
          states.add((hasSubroute, shouldHideNavigation));
        },
      );
      final root = MaterialPageRoute<void>(
        builder: (_) => const SizedBox.shrink(),
      );
      final oldSession = MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/skill-session'),
        builder: (_) => const SizedBox.shrink(),
      );
      final replacement = MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/profile'),
        builder: (_) => const SizedBox.shrink(),
      );

      observer.didPush(root, null);
      observer.didPush(oldSession, root);
      expect(states.last, (true, true));

      observer.didReplace(newRoute: replacement, oldRoute: oldSession);
      expect(states.last, (true, false));
    });
  });
}

class _TestPopupRoute extends PopupRoute<void> {
  @override
  Color? get barrierColor => Colors.black54;

  @override
  bool get barrierDismissible => false;

  @override
  String? get barrierLabel => 'test popup';

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => const SizedBox.shrink();

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}
