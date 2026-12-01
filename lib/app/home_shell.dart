import 'package:material_ui/material_ui.dart';

import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/app/app_services.dart';
import 'package:trading_app/features/holdings/presentation/holdings_screen.dart';
import 'package:trading_app/features/market/presentation/market_screen.dart';
import 'package:trading_app/features/trading/presentation/orders_screen.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_screen.dart';

/// Bottom navigation between the four main screens.
///
/// Only the visible tab is mounted, so hidden screens don't rebuild on
/// every tick. Coming back to a tab builds it fresh from the store's
/// current quotes (so prices are never stale), and `PageStorageKey`s on
/// the lists restore the scroll position.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final currentTab = AppScope.of(context).currentTab;
    return ValueListenableBuilder<HomeTab>(
      valueListenable: currentTab,
      builder: (context, tab, _) => Column(
        children: [
          Expanded(
            // The NavigationBar below handles the bottom inset.
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              child: KeyedSubtree(
                key: ValueKey(tab),
                child: switch (tab) {
                  HomeTab.watchlist => const WatchlistScreen(),
                  HomeTab.market => const MarketScreen(),
                  HomeTab.holdings => const HoldingsScreen(),
                  HomeTab.orders => const OrdersScreen(),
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
              onDestinationSelected: (index) => currentTab.value = HomeTab.values[index],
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
      ),
    );
  }
}
