import 'package:material_ui/material_ui.dart';

import 'package:trading_app/features/watchlist/application/watchlist_controller.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';

/// Asks for a new watchlist name and creates it.
Future<void> createWatchlist(BuildContext context, WatchlistController controller) async {
  if (!controller.canCreate) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('You can have at most ${WatchlistController.maxWatchlists} watchlists'),
      ),
    );
    return;
  }
  final name = await showDialog<String>(
    context: context,
    builder: (_) => _NameDialog(
      title: 'New watchlist',
      confirmLabel: 'Create',
      validate: controller.validateName,
    ),
  );
  if (name != null) controller.create(name);
}

Future<void> renameWatchlist(
  BuildContext context,
  WatchlistController controller,
  Watchlist watchlist,
) async {
  final name = await showDialog<String>(
    context: context,
    builder: (_) => _NameDialog(
      title: 'Rename watchlist',
      confirmLabel: 'Save',
      initialName: watchlist.name,
      validate: (value) => controller.validateName(value, excludingId: watchlist.id),
    ),
  );
  if (name != null) controller.rename(watchlist.id, name);
}

Future<void> deleteWatchlist(
  BuildContext context,
  WatchlistController controller,
  Watchlist watchlist,
) async {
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
  if (confirmed ?? false) controller.delete(watchlist.id);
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
        key: const Key('watchlist-name-field'),
        controller: _name,
        autofocus: true,
        maxLength: WatchlistController.maxNameLength,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(labelText: 'Name', errorText: _error),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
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
