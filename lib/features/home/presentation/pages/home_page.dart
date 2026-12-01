import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/features/holdings/presentation/pages/holdings_page.dart';
import 'package:trading_app/features/home/presentation/home_tab.dart';
import 'package:trading_app/features/market/presentation/pages/market_page.dart';
import 'package:trading_app/features/trading/presentation/pages/orders_page.dart';
import 'package:trading_app/features/watchlist/presentation/pages/watchlist_page.dart';

/// The four main tabs with the bottom navigation bar.
///
/// Every tab is the same route (`/home/:tab`, see `homePageRoute`), so
/// switching tabs updates this page in place rather than stacking pages.
/// Only the visible tab is built, so hidden tabs don't rebuild on every
/// price tick. Coming back to a tab builds it fresh from the current
/// prices, and the `PageStorageKey`s on the lists restore the scroll
/// position.
class HomePage extends StatelessWidget {
  const HomePage({required this.tab, super.key});

  final HomeTab tab;

  static const String path = '/home/:tab';

  static String route(HomeTab tab) => tab.route;

  /// The same for every tab: what keeps this one page (and its scroll
  /// positions) when the tab changes.
  static const ValueKey<String> pageKey = ValueKey('home-page');

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          // The NavigationBar below handles the bottom inset.
          child: MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: KeyedSubtree(
              key: ValueKey(tab),
              child: switch (tab) {
                HomeTab.watchlist => const WatchlistPage(),
                HomeTab.market => const MarketPage(),
                HomeTab.holdings => const HoldingsPage(),
                HomeTab.orders => const OrdersPage(),
              },
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant, width: 0.6),
            ),
          ),
          child: NavigationBar(
            selectedIndex: tab.index,
            onDestinationSelected: (index) => context.go(HomeTab.values[index].route),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.bookmark_border),
                selectedIcon: Icon(Icons.bookmark),
                label: 'Watchlist',
              ),
              NavigationDestination(
                icon: Icon(Icons.trending_up),
                label: 'Markets',
              ),
              NavigationDestination(
                icon: Icon(Icons.work_outline),
                selectedIcon: Icon(Icons.work),
                label: 'Holdings',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long),
                label: 'Orders',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
