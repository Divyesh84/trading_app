import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/shared/widgets/empty_state.dart';
import 'package:trading_app/core/shared/widgets/sheet_layout.dart';
import 'package:trading_app/core/theme/numeric_text.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/market/presentation/widgets/feed_status_button.dart';
import 'package:trading_app/features/market/presentation/widgets/market_index_strip.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_row.dart';
import 'package:trading_app/features/trading/presentation/pages/order_ticket_page.dart';
import 'package:trading_app/features/trading/presentation/widgets/trade_fab.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/presentation/bloc/watchlist_bloc.dart';
import 'package:trading_app/features/watchlist/presentation/widgets/manage_watchlists_sheet.dart';
import 'package:trading_app/features/watchlist/presentation/widgets/stock_picker_sheet.dart';
import 'package:trading_app/features/watchlist/presentation/widgets/watchlist_dialogs.dart';

// Keys for finding these widgets in tests.
const ValueKey<String> emptyWatchlistKey = ValueKey('empty-watchlist');
const ValueKey<String> manageWatchlistsKey = ValueKey('manage-watchlists');
const ValueKey<String> searchAddKey = ValueKey('search-add');

/// Watchlists: switch between lists, search & add stocks, long-press to
/// reorder, swipe to remove, tap to trade.
///
/// This screen rebuilds when the *lists* change (add, remove, reorder...),
/// never on price ticks; each row's price cells listen to their own quote.
/// A change that can't be made is shown as a snackbar.
class WatchlistPage extends StatelessWidget {
  const WatchlistPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<WatchlistBloc, WatchlistState>(
      listenWhen: (previous, current) => current.failure != null && current.failure != previous.failure,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(state.failure!.message))),
      builder: (context, state) {
        final selected = state.watchlists.selected;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Watchlist'),
            actions: const [FeedStatusButton(), SizedBox(width: 4)],
          ),
          floatingActionButton: const TradeFab(),
          body: SheetLayout(
            header: Column(
              children: [
                const MarketIndexStrip(),
                _WatchlistTabs(watchlists: state.watchlists),
              ],
            ),
            floating: selected == null
                ? null
                : _SearchAddBar(
                    count: selected.symbols.length,
                    onTap: () => _editStocks(context, selected),
                  ),
            child: switch (selected) {
              null => EmptyState(
                  icon: Icons.bookmark_border,
                  title: 'No watchlists',
                  message: 'Create a watchlist to track stocks you care about.',
                  actionLabel: 'Create watchlist',
                  onAction: () => createWatchlist(context),
                ),
              Watchlist watchlist when watchlist.isEmpty => EmptyState(
                  key: emptyWatchlistKey,
                  icon: Icons.playlist_add,
                  title: '"${watchlist.name}" is empty',
                  message: 'Search and add stocks to see their live prices here.',
                  actionLabel: 'Add stocks',
                  onAction: () => _editStocks(context, watchlist),
                ),
              Watchlist watchlist => _WatchlistBody(watchlist: watchlist),
            },
          ),
        );
      },
    );
  }
}

Future<void> _editStocks(BuildContext context, Watchlist watchlist) async {
  final watchlists = context.read<WatchlistBloc>();
  final selection = await showStockPicker(context, watchlist);
  if (selection != null) watchlists.add(UpdateWatchlistStocksEvent(watchlist.id, selection));
}

/// Underlined tabs, one per watchlist, plus the "manage watchlists" button
/// (create, rename, delete and reorder live in that sheet).
class _WatchlistTabs extends StatelessWidget {
  const _WatchlistTabs({required this.watchlists});

  final WatchlistCollection watchlists;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedId = watchlists.selectedId;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: SizedBox(
        height: 46,
        child: Row(
          children: [
            Expanded(
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                children: [
                  for (final list in watchlists.watchlists)
                    _Tab(
                      key: ValueKey('tab-${list.id}'),
                      name: list.name,
                      count: list.symbols.length,
                      selected: list.id == selectedId,
                      onTap: () => context.read<WatchlistBloc>().add(SelectWatchlistEvent(list.id)),
                    ),
                ],
              ),
            ),
            // Accent-tinted so it reads as an action, not another tab.
            Padding(
              padding: const EdgeInsets.only(left: 4, right: 12),
              child: Tooltip(
                message: 'Manage watchlists',
                child: Material(
                  color: theme.colorScheme.primary.withValues(alpha: 0.14),
                  shape: const CircleBorder(),
                  child: InkWell(
                    key: manageWatchlistsKey,
                    customBorder: const CircleBorder(),
                    onTap: () => manageWatchlists(context),
                    child: SizedBox.square(
                      dimension: 38,
                      child: Icon(Icons.edit_outlined, size: 19, color: theme.colorScheme.primary),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    super.key,
    required this.name,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: selected ? scheme.primary : Colors.transparent, width: 2),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              name,
              style: theme.textTheme.titleSmall?.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: theme.textTheme.labelSmall.tabular.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

/// The search field at the top of the list. Opens the stock picker.
class _SearchAddBar extends StatelessWidget {
  const _SearchAddBar({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Material(
        color: theme.colorScheme.surface,
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          key: searchAddKey,
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(Icons.search, size: 20, color: muted),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Search & add',
                    style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                  ),
                ),
                Text(
                  '$count/${StockUniverse.all.length}',
                  style: theme.textTheme.bodySmall.tabular.copyWith(color: muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WatchlistBody extends StatelessWidget {
  const _WatchlistBody({required this.watchlist});

  final Watchlist watchlist;

  void _remove(BuildContext context, String symbol, int index) {
    // Captured now: the row's context is gone by the time Undo is tapped.
    final watchlists = context.read<WatchlistBloc>();
    final messenger = ScaffoldMessenger.of(context);
    watchlists.add(RemoveStockFromWatchlistEvent(watchlist.id, symbol));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$symbol removed from ${watchlist.name}'),
          persist: false,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => watchlists.add(AddStockToWatchlistEvent(watchlist.id, symbol, index: index)),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ReorderableListView.builder(
      key: PageStorageKey('watchlist-${watchlist.id}'),
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.only(bottom: TradeFab.clearance),
      itemCount: watchlist.symbols.length,
      onReorderItem: (oldIndex, newIndex) => context
          .read<WatchlistBloc>()
          .add(ReorderWatchlistStocksEvent(watchlist.id, oldIndex, newIndex)),
      footer: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'Long-press a stock to reorder · swipe left to remove',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ),
      itemBuilder: (context, index) {
        final symbol = watchlist.symbols[index];
        // Keyed by symbol, so after a reorder every row is matched to
        // its stock by key: a price subscription can never be left
        // bound to the row of a different stock.
        return Dismissible(
          key: ValueKey('${watchlist.id}/$symbol'),
          direction: DismissDirection.endToStart,
          background: const _RemoveBackground(),
          onDismissed: (_) => _remove(context, symbol, index),
          child: ReorderableDelayedDragStartListener(
            index: index,
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  QuoteRow(
                    key: ValueKey('row-$symbol'),
                    symbol: symbol,
                    onTap: () => OrderTicketPage.open(context, symbol),
                  ),
                  const Divider(height: 1, indent: 16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RemoveBackground extends StatelessWidget {
  const _RemoveBackground();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.errorContainer,
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Remove', style: TextStyle(color: colors.onErrorContainer)),
              const SizedBox(width: 8),
              Icon(Icons.delete_outline, color: colors.onErrorContainer),
            ],
          ),
        ),
      ),
    );
  }
}
