import 'package:go_router/go_router.dart';

import 'package:trading_app/core/navigation/route_generator_util.dart';
import 'package:trading_app/features/home/presentation/home_tab.dart';

/// The app's routes: the tabs, with the order ticket and the order
/// confirmation opened on top of them. The routes themselves are in
/// `route_generator_util.dart`; each page owns its `path` and builds its
/// own locations with `route(...)`.
abstract final class RouteGenerator {
  static String get initialRoute => HomeTab.watchlist.route;

  /// A new router. Each app creates its own, so a fresh app (or test)
  /// always starts on the first tab.
  static GoRouter createRouter() => GoRouter(
        initialLocation: initialRoute,
        routes: [
          rootRoute,
          homePageRoute,
          orderTicketPageRoute,
          orderConfirmationPageRoute,
        ],
        // A location that matches no page opens the first tab.
        onException: (_, _, router) => router.go(initialRoute),
      );
}
