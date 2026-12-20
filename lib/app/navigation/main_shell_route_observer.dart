import 'package:flutter/widgets.dart';


class MainShellRouteObserver extends NavigatorObserver {
  MainShellRouteObserver({required this.onRouteStateChanged});

  final void Function(bool hasSubroute, bool shouldHideNavigation)
  onRouteStateChanged;
  final List<Route<dynamic>> _routes = [];

  static const Set<String> _hiddenNavigationRoutes = {
    '/skill-session',
    '/spend-session',
    '/schulte',
    '/stroop',
  };

  void _publish() {

    final pageRouteCount = _routes.whereType<PageRoute<dynamic>>().length;
    final hasSubroute = pageRouteCount > 1;
    final hasPopupRoute = _routes.any((route) => route is PopupRoute<dynamic>);
    final hasSessionRoute = _routes.any(
      (route) => _hiddenNavigationRoutes.contains(route.settings.name),
    );
    onRouteStateChanged(hasSubroute, hasSessionRoute || hasPopupRoute);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _routes.add(route);
    _publish();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _publish();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _publish();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute != null) _routes.remove(oldRoute);
    if (newRoute != null) _routes.add(newRoute);
    _publish();
  }
}
