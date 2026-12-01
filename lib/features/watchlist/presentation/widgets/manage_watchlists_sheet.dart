import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/presentation/bloc/watchlist_bloc.dart';
import 'package:trading_app/features/watchlist/presentation/widgets/watchlist_dialogs.dart';

// Keys for finding these widgets in tests.
const ValueKey<String> newWatchlistKey = ValueKey('new-watchlist');

enum _SheetAction { create }

/// Opens the "Manage watchlists" sheet: reorder (drag), rename, delete,
/// open, or create a watchlist. Creating closes the sheet first so the new,
/// empty watchlist is shown straight away.
Future<void> manageWatchlists(BuildContext context) async {
  final action = await showModalBottomSheet<_SheetAction>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const ManageWatchlistsSheet(),
  );
  if (action == _SheetAction.create && context.mounted) {
    await createWatchlist(context);
  }
}

class ManageWatchlistsSheet extends StatelessWidget {
  const ManageWatchlistsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return BlocBuilder<WatchlistBloc, WatchlistState>(
      builder: (context, state) {
        final watchlists = state.watchlists;
        final lists = watchlists.watchlists;
        final selectedId = watchlists.selectedId;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Manage watchlists',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      '${lists.length}/${WatchlistCollection.maxWatchlists}',
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: Text(
                  'Drag to reorder · tap a watchlist to open it',
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: lists.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(
                          'No watchlists yet.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                        ),
                      )
                    : ReorderableListView.builder(
                        shrinkWrap: true,
                        buildDefaultDragHandles: false,
                        itemCount: lists.length,
                        onReorderItem: (oldIndex, newIndex) =>
                            context.read<WatchlistBloc>().add(ReorderWatchlistsEvent(oldIndex, newIndex)),
                        itemBuilder: (context, index) => _WatchlistTile(
                          key: ValueKey(lists[index].id),
                          index: index,
                          watchlist: lists[index],
                          selected: lists[index].id == selectedId,
                        ),
                      ),
              ),
              const Divider(height: 1),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: OutlinedButton.icon(
                    key: newWatchlistKey,
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                    onPressed: watchlists.canCreate
                        ? () => Navigator.of(context).pop(_SheetAction.create)
                        : null,
                    icon: const Icon(Icons.add),
                    label: Text(
                      watchlists.canCreate
                          ? 'New watchlist'
                          : 'Limit of ${WatchlistCollection.maxWatchlists} watchlists reached',
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// `≡  Banks            ✎  🗑`
///    `4 stocks`
class _WatchlistTile extends StatelessWidget {
  const _WatchlistTile({
    super.key,
    required this.index,
    required this.watchlist,
    required this.selected,
  });

  final int index;
  final Watchlist watchlist;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final count = watchlist.symbols.length;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () {
          context.read<WatchlistBloc>().add(SelectWatchlistEvent(watchlist.id));
          Navigator.of(context).pop();
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
          child: Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Icon(
                    Icons.drag_indicator,
                    key: ValueKey('drag-${watchlist.id}'),
                    color: scheme.outline,
                    semanticLabel: 'Reorder ${watchlist.name}',
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      watchlist.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: selected ? scheme.primary : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$count ${count == 1 ? 'stock' : 'stocks'}',
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: ValueKey('rename-${watchlist.id}'),
                tooltip: 'Rename',
                onPressed: () => renameWatchlist(context, watchlist),
                icon: Icon(Icons.edit_outlined, color: scheme.onSurfaceVariant),
              ),
              IconButton(
                key: ValueKey('delete-${watchlist.id}'),
                tooltip: 'Delete',
                onPressed: () => deleteWatchlist(context, watchlist),
                icon: Icon(Icons.delete_outline, color: scheme.error),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
