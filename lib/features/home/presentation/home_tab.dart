/// The bottom-navigation destinations, in bar order.
///
/// In its own file so any page can link to a tab (`context.go(
/// HomeTab.holdings.route)`) without importing the home page, which
/// imports every tab.
enum HomeTab {
  watchlist,
  market,
  holdings,
  orders;

  /// This tab's location: `/home/watchlist`, `/home/market` and so on
  /// (see `HomePage.path`).
  String get route => '/home/$name';

  /// The tab named [name], or null if there is none.
  static HomeTab? fromName(String? name) => name == null ? null : values.asNameMap()[name];
}
