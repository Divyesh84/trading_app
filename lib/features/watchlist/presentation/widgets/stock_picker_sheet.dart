import 'package:material_ui/material_ui.dart';

import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/market/presentation/widgets/flashing_price.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_builder.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_row.dart';
import 'package:trading_app/features/watchlist/domain/entities/watchlist.dart';

// Keys for finding these widgets in tests.
const ValueKey<String> pickerSaveKey = ValueKey('picker-save');
const ValueKey<String> pickerSearchKey = ValueKey('picker-search');

/// Search over all tradable stocks with the watchlist's members ticked.
/// Returns the new selection, or null if dismissed.
Future<Set<String>?> showStockPicker(BuildContext context, Watchlist watchlist) =>
    showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => StockPickerSheet(watchlist: watchlist),
    );

class StockPickerSheet extends StatefulWidget {
  const StockPickerSheet({required this.watchlist, super.key});

  final Watchlist watchlist;

  @override
  State<StockPickerSheet> createState() => _StockPickerSheetState();
}

class _StockPickerSheetState extends State<StockPickerSheet> {
  late final Set<String> _selected = {...widget.watchlist.symbols};
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _toggle(String symbol, bool selected) {
    setState(() {
      if (selected) {
        _selected.add(symbol);
      } else {
        _selected.remove(symbol);
      }
    });
  }

  List<Stock> get _matches {
    final query = _query.text.trim().toLowerCase();
    if (query.isEmpty) {
      return StockUniverse.all;
    }
    return [
      for (final stock in StockUniverse.all)
        if (stock.symbol.toLowerCase().contains(query) || stock.name.toLowerCase().contains(query))
          stock,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final unchanged = _selected.length == widget.watchlist.symbols.length &&
        widget.watchlist.symbols.every(_selected.contains);
    final matches = _matches;

    return Padding(
      // Keep the sheet above the on-screen keyboard while searching.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(widget.watchlist.name, style: theme.textTheme.titleMedium),
                  ),
                  Text(
                    '${_selected.length}/${StockUniverse.all.length} selected',
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: TextField(
                key: pickerSearchKey,
                controller: _query,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Search e.g. infy, bank, tata',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true,
                  fillColor: theme.colorScheme.surfaceContainerHigh,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: matches.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        'No stock matches "${_query.text.trim()}"',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                      ),
                    )
                  : ListView(
                      shrinkWrap: true,
                      children: [
                        for (final stock in matches)
                          CheckboxListTile(
                            key: ValueKey('pick-${stock.symbol}'),
                            controlAffinity: ListTileControlAffinity.leading,
                            value: _selected.contains(stock.symbol),
                            onChanged: (value) => _toggle(stock.symbol, value ?? false),
                            title: Text(
                              stock.symbol,
                              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Row(
                              children: [
                                const ExchangeTag(),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(stock.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                                ),
                              ],
                            ),
                            secondary: QuoteBuilder(
                              symbol: stock.symbol,
                              builder: (context, quote) =>
                                  FlashingPrice(quote: quote, colorByChange: true),
                            ),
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
                  key: pickerSaveKey,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  onPressed: unchanged ? null : () => Navigator.of(context).pop(Set.of(_selected)),
                  child: const Text('Save'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
