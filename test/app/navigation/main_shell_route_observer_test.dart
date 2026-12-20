import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/app/navigation/main_shell_route_observer.dart';

void main() {
  test('keeps navigation visible for details and hides it for sessions', () {
    final states = <(bool, bool)>[];
    final observer = MainShellRouteObserver(
      onRouteStateChanged: (hasSubroute, shouldHideNavigation) {
        states.add((hasSubroute, shouldHideNavigation));
      },
    );

    PageRoute<void> route(String name) => PageRouteBuilder<void>(
      settings: RouteSettings(name: name),
      pageBuilder: (context, animation, secondaryAnimation) =>
          const SizedBox.shrink(),
    );

    final home = route('/home');
    final profile = route('/profile');
    final session = route('/skill-session');

    observer.didPush(home, null);
    expect(states.last, (false, false));

    observer.didPush(profile, home);
    expect(states.last, (true, false));

    observer.didPush(session, profile);
    expect(states.last, (true, true));

    observer.didPop(session, profile);
    expect(states.last, (true, false));

    observer.didPop(profile, home);
    expect(states.last, (false, false));
  });
}
