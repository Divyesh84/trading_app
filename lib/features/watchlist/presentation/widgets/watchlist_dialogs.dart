import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist_collection.dart';
import 'package:trading_app/features/watchlist/domain/failures/watchlist_failure.dart';
import 'package:trading_app/features/watchlist/presentation/bloc/watchlist_bloc.dart';

// Keys for finding these widgets in tests.
const ValueKey<String> watchlistNameFieldKey = ValueKey('watchlist-name-field');

/// Asks for a new watchlist name and creates it. The name is checked as
/// it's typed, with the same rules the create use case enforces.
Future<void> createWatchlist(BuildContext context) async {
  final watchlists = context.read<WatchlistBloc>();
  if (!watchlists.state.watchlists.canCreate) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(const WatchlistLimitReached(WatchlistCollection.maxWatchlists).message)),
    );
    return;
  }
  final name = await showDialog<String>(
    context: context,
    builder: (_) => _NameDialog(
      title: 'New watchlist',
      confirmLabel: 'Create',
      validate: (value) => watchlists.state.watchlists.validateName(value)?.message,
    ),
  );
  if (name != null) {
    watchlists.add(CreateWatchlistEvent(name));
  }
}

Future<void> renameWatchlist(BuildContext context, Watchlist watchlist) async {
  final watchlists = context.read<WatchlistBloc>();
  final name = await showDialog<String>(
    context: context,
    builder: (_) => _NameDialog(
      title: 'Rename watchlist',
      confirmLabel: 'Save',
      initialName: watchlist.name,
      validate: (value) => watchlists.state.watchlists.validateName(value, excludingId: watchlist.id)?.message,
    ),
  );
  if (name != null) {
    watchlists.add(RenameWatchlistEvent(watchlist.id, name));
  }
}

Future<void> deleteWatchlist(BuildContext context, Watchlist watchlist) async {
  final watchlists = context.read<WatchlistBloc>();
  final count = watchlist.symbols.length;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Delete "${watchlist.name}"?'),
      content: Text(
        count == 0
            ? 'This watchlist is empty.'
            : 'Its $count ${count == 1 ? 'stock' : 'stocks'} will be removed from this list. '
                'Your holdings are not affected.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirmed ?? false) {
    watchlists.add(DeleteWatchlistEvent(watchlist.id));
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.confirmLabel,
    required this.validate,
    this.initialName = '',
  });

  final String title;
  final String confirmLabel;
  final String initialName;
  final String? Function(String name) validate;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _name = TextEditingController(text: widget.initialName);
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final error = widget.validate(_name.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(_name.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: watchlistNameFieldKey,
        controller: _name,
        autofocus: true,
        maxLength: WatchlistCollection.maxNameLength,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(labelText: 'Name', errorText: _error),
        onChanged: (_) {
          if (_error != null) {
            setState(() => _error = null);
          }
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}
