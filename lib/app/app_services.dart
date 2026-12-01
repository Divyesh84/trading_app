import 'package:flutter/foundation.dart';

/// The bottom-navigation destinations.
enum HomeTab { watchlist, market, holdings, orders }

/// Debug/display preferences that live for the session.
class AppSettings {
  final ValueNotifier<bool> showPerformanceOverlay = ValueNotifier<bool>(false);

  void dispose() => showPerformanceOverlay.dispose();
}

/// What the screens still reach through `AppScope.of(context)`: the
/// selected tab and the debug settings (both move to the router and a
/// cubit next). Built by `configureDependencies` (see
/// `core/injector/injector.dart`). Prices, the feed, watchlists and the
/// portfolio live in their own blocs.
class AppServices {
  final AppSettings settings = AppSettings();
  final ValueNotifier<HomeTab> currentTab = ValueNotifier<HomeTab>(HomeTab.watchlist);

  void dispose() {
    settings.dispose();
    currentTab.dispose();
  }
}
