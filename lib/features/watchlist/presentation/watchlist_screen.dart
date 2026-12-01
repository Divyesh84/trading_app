import 'package:material_ui/material_ui.dart';

import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/core/theme/numeric_text.dart';
import 'package:trading_app/core/widgets/empty_state.dart';
import 'package:trading_app/core/widgets/sheet_layout.dart';
import 'package:trading_app/features/market/domain/stock.dart';
import 'package:trading_app/features/market/presentation/widgets/feed_status_button.dart';
import 'package:trading_app/features/market/presentation/widgets/market_index_strip.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_row.dart';
import 'package:trading_app/features/trading/presentation/order_ticket_screen.dart';
import 'package:trading_app/features/watchlist/application/watchlist_controller.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';
import 'package:trading_app/features/watchlist/presentation/stock_picker_sheet.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_dialogs.dart';

/// Watchlists: switch between lists, search & add stocks, long-press to
/// reorder, swipe to remove, tap to trade.
///
/// This screen rebuilds when the *lists* change (add, remove, reorder...),
/// never on price ticks; each row's price cells listen to their own quote.
class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final controller = services.watchlists;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final selected = controller.selected;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Watchlist'),
            actions: [
              const FeedStatusButton(),
              if (selected != null) _WatchlistMenu(controller: controller, watchlist: selected),
              const SizedBox(width: 4),
            ],
          ),
          body: SheetLayout(
            header: Column(
              children: [
                MarketIndexStrip(quotes: services.quotes),
                _WatchlistTabs(controller: controller),
              ],
            ),
            floating: selected == null
                ? null
                : _SearchAddBar(
                    count: selected.symbols.length,
                    onTap: () => _editStocks(context, controller, selected),
                  ),
            child: switch (selected) {
              null => EmptyState(
                  icon: Icons.bookmark_border,
                  title: 'No watchlists',
                  message: 'Create a watchlist to track stocks you care about.',
                  actionLabel: 'Create watchlist',
                  onAction: () => createWatchlist(context, controller),
                ),
              Watchlist watchlist when watchlist.isEmpty => EmptyState(
                  key: const Key('empty-watchlist'),
                  icon: Icons.playlist_add,
                  title: '"${watchlist.name}" is empty',
                  message: 'Search and add stocks to see their live prices here.',
                  actionLabel: 'Add stocks',
                  onAction: () => _editStocks(context, controller, watchlist),
                ),
              Watchlist watchlist => _WatchlistBody(controller: controller, watchlist: watchlist),
            },
          ),
        );
      },
    );
  }
}

Future<void> _editStocks(
  BuildContext context,
  WatchlistController controller,
  Watchlist watchlist,
) async {
  final selection = await showStockPicker(context, watchlist);
  if (selection != null) controller.setSymbols(watchlist.id, selection);
}

/// Underlined tabs, one per watchlist, plus a "new watchlist" button.
class _WatchlistTabs extends StatelessWidget {
  const _WatchlistTabs({required this.controller});

  final WatchlistController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedId = controller.selected?.id;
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
                  for (final list in controller.watchlists)
                    _Tab(
                      key: ValueKey('tab-${list.id}'),
                      name: list.name,
                      count: list.symbols.length,
                      selected: list.id == selectedId,
                      onTap: () => controller.select(list.id),
                    ),
                ],
              ),
            ),
            IconButton(
              key: const Key('new-watchlist'),
              tooltip: 'New watchlist',
              onPressed: () => createWatchlist(context, controller),
              icon: const Icon(Icons.add, size: 22),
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
          key: const Key('search-add'),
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

enum _MenuAction { rename, delete }

class _WatchlistMenu extends StatelessWidget {
  const _WatchlistMenu({required this.controller, required this.watchlist});

  final WatchlistController controller;
  final Watchlist watchlist;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_MenuAction>(
      key: const Key('watchlist-menu'),
      tooltip: 'Watchlist options',
      onSelected: (action) => switch (action) {
        _MenuAction.rename => renameWatchlist(context, controller, watchlist),
        _MenuAction.delete => deleteWatchlist(context, controller, watchlist),
      },
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: _MenuAction.rename,
          child: ListTile(leading: Icon(Icons.edit_outlined), title: Text('Rename')),
        ),
        PopupMenuItem(
          value: _MenuAction.delete,
          child: ListTile(leading: Icon(Icons.delete_outline), title: Text('Delete')),
        ),
      ],
    );
  }
}

class _WatchlistBody extends StatelessWidget {
  const _WatchlistBody({required this.controller, required this.watchlist});

  final WatchlistController controller;
  final Watchlist watchlist;

  void _remove(BuildContext context, String symbol, int index) {
    final messenger = ScaffoldMessenger.of(context);
    controller.removeSymbol(watchlist.id, symbol);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$symbol removed from ${watchlist.name}'),
          persist: false,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => controller.insertSymbol(watchlist.id, symbol, index),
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
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: watchlist.symbols.length,
      onReorderItem: (oldIndex, newIndex) =>
          controller.reorder(watchlist.id, oldIndex, newIndex),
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
                    onTap: () => OrderTicketScreen.open(context, symbol),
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
