import 'package:material_ui/material_ui.dart';

import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/features/market/domain/stock.dart';
import 'package:trading_app/features/market/presentation/widgets/flashing_price.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';

/// Shows all tradable stocks with the watchlist's members ticked. Returns
/// the new selection, or null if dismissed.
Future<Set<String>?> showStockPicker(BuildContext context, Watchlist watchlist) =>
    showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => StockPickerSheet(watchlist: watchlist),
    );

class StockPickerSheet extends StatefulWidget {
  const StockPickerSheet({super.key, required this.watchlist});

  final Watchlist watchlist;

  @override
  State<StockPickerSheet> createState() => _StockPickerSheetState();
}

class _StockPickerSheetState extends State<StockPickerSheet> {
  late final Set<String> _selected = {...widget.watchlist.symbols};

  void _toggle(String symbol, bool selected) {
    setState(() {
      if (selected) {
        _selected.add(symbol);
      } else {
        _selected.remove(symbol);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final quotes = AppScope.of(context).quotes;
    final theme = Theme.of(context);
    final unchanged = _selected.length == widget.watchlist.symbols.length &&
        widget.watchlist.symbols.every(_selected.contains);

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Stocks in "${widget.watchlist.name}"', style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  '${_selected.length} of ${StockUniverse.all.length} selected · '
                  'untick to remove',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final stock in StockUniverse.all)
                  CheckboxListTile(
                    key: ValueKey('pick-${stock.symbol}'),
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _selected.contains(stock.symbol),
                    onChanged: (value) => _toggle(stock.symbol, value ?? false),
                    title: Text(stock.symbol),
                    subtitle: Text(stock.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    secondary: FlashingPrice(quote: quotes.listenable(stock.symbol)),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: FilledButton(
                key: const Key('picker-save'),
                onPressed: unchanged ? null : () => Navigator.of(context).pop(Set.of(_selected)),
                child: const Text('Save'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
