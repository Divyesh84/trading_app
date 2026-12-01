import 'package:material_ui/material_ui.dart';

import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/core/widgets/empty_state.dart';
import 'package:trading_app/features/market/presentation/widgets/feed_status_button.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_row.dart';
import 'package:trading_app/features/trading/presentation/order_ticket_screen.dart';
import 'package:trading_app/features/watchlist/application/watchlist_controller.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';
import 'package:trading_app/features/watchlist/presentation/stock_picker_sheet.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_dialogs.dart';

/// Watchlists: switch between lists, add stocks, drag to reorder, swipe to
/// remove, tap to trade.
///
/// This screen rebuilds when the *lists* change (add, remove, reorder...),
/// never on price ticks; each row's price cells listen to their own quote.
class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context).watchlists;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final selected = controller.selected;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Watchlists'),
            actions: [
              const FeedStatusButton(),
              if (selected != null) _WatchlistMenu(controller: controller, watchlist: selected),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(52),
              child: _WatchlistTabs(controller: controller),
            ),
          ),
          body: switch (selected) {
            null => EmptyState(
                icon: Icons.bookmarks_outlined,
                title: 'No watchlists',
                message: 'Create a watchlist to track stocks you care about.',
                actionLabel: 'Create watchlist',
                onAction: () => createWatchlist(context, controller),
              ),
            Watchlist watchlist when watchlist.isEmpty => EmptyState(
                key: const Key('empty-watchlist'),
                icon: Icons.playlist_add,
                title: '"${watchlist.name}" is empty',
                message: 'Add stocks to see their live prices here.',
                actionLabel: 'Add stocks',
                onAction: () => _editStocks(context, controller, watchlist),
              ),
            Watchlist watchlist => _WatchlistBody(controller: controller, watchlist: watchlist),
          },
          floatingActionButton: selected == null
              ? null
              : FloatingActionButton.extended(
                  heroTag: 'add-stocks',
                  onPressed: () => _editStocks(context, controller, selected),
                  icon: const Icon(Icons.add),
                  label: const Text('Add stocks'),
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

class _WatchlistTabs extends StatelessWidget {
  const _WatchlistTabs({required this.controller});

  final WatchlistController controller;

  @override
  Widget build(BuildContext context) {
    final selectedId = controller.selected?.id;
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        children: [
          for (final list in controller.watchlists)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                key: ValueKey('tab-${list.id}'),
                showCheckmark: false,
                label: Text('${list.name} · ${list.symbols.length}'),
                selected: list.id == selectedId,
                onSelected: (_) => controller.select(list.id),
              ),
            ),
          ActionChip(
            key: const Key('new-watchlist'),
            avatar: const Icon(Icons.add, size: 18),
            label: const Text('New'),
            onPressed: () => createWatchlist(context, controller),
          ),
        ],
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
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
          child: Row(
            children: [
              Icon(Icons.swipe_left_outlined, size: 16, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Hold & drag to reorder · swipe left to remove · tap to trade',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ReorderableListView.builder(
            key: PageStorageKey('watchlist-${watchlist.id}'),
            buildDefaultDragHandles: false,
            padding: const EdgeInsets.only(bottom: 96), // clear of the FAB
            itemCount: watchlist.symbols.length,
            onReorderItem: (oldIndex, newIndex) =>
                controller.reorder(watchlist.id, oldIndex, newIndex),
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
                    child: QuoteRow(
                      key: ValueKey('row-$symbol'),
                      symbol: symbol,
                      onTap: () => OrderTicketScreen.open(context, symbol),
                      trailing: ReorderableDragStartListener(
                        index: index,
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Icon(
                            Icons.drag_indicator,
                            semanticLabel: 'Reorder $symbol',
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _RemoveBackground extends StatelessWidget {
  const _RemoveBackground();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.errorContainer,
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Remove', style: TextStyle(color: scheme.onErrorContainer)),
              const SizedBox(width: 8),
              Icon(Icons.delete_outline, color: scheme.onErrorContainer),
            ],
          ),
        ),
      ),
    );
  }
}
