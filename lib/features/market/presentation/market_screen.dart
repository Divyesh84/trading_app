import 'package:material_ui/material_ui.dart';

import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/core/money/money_format.dart';
import 'package:trading_app/core/theme/market_colors.dart';
import 'package:trading_app/core/theme/numeric_text.dart';
import 'package:trading_app/features/market/application/quote_store.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/market/domain/stock.dart';
import 'package:trading_app/features/market/presentation/widgets/feed_status_button.dart';
import 'package:trading_app/features/market/presentation/widgets/flashing_price.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_change.dart';
import 'package:trading_app/features/trading/presentation/order_ticket_screen.dart';

// Fixed column widths keep numbers aligned down the table; with tabular
// figures the digits don't shift as prices change.
const double _ltpWidth = 92;
const double _changeWidth = 70;
const double _percentWidth = 66;

/// Market overview: every instrument with live LTP, change and change %.
class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final quotes = AppScope.of(context).quotes;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Markets'),
        actions: const [FeedStatusButton(), SizedBox(width: 8)],
      ),
      body: Column(
        children: [
          MarketBreadthBar(quotes: quotes),
          const _TableHeader(),
          const Divider(height: 1),
          Expanded(
            child: ListView.separated(
              key: const PageStorageKey('market-list'),
              itemCount: StockUniverse.all.length,
              separatorBuilder: (_, _) => const Divider(height: 1, indent: 16),
              itemBuilder: (context, index) {
                final symbol = StockUniverse.all[index].symbol;
                return MarketRow(key: ValueKey(symbol), symbol: symbol);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      letterSpacing: 0.6,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Row(
        children: [
          Expanded(child: Text('SYMBOL', style: style)),
          SizedBox(width: _ltpWidth, child: Text('LTP', style: style, textAlign: TextAlign.end)),
          SizedBox(width: _changeWidth, child: Text('CHG', style: style, textAlign: TextAlign.end)),
          SizedBox(width: _percentWidth, child: Text('CHG %', style: style, textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}

/// One instrument in the market table. The static parts are built once;
/// the LTP, change, change % and day range cells each listen to this
/// instrument's quote only.
class MarketRow extends StatelessWidget {
  const MarketRow({super.key, required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    final quote = AppScope.of(context).quotes.listenable(symbol);
    final theme = Theme.of(context);
    final numberStyle = theme.textTheme.bodyMedium;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    return RepaintBoundary(
      child: InkWell(
        onTap: () => OrderTicketScreen.open(context, symbol),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      symbol,
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    ValueListenableBuilder<Quote>(
                      valueListenable: quote,
                      builder: (context, current, _) => Text(
                        'H ${MoneyFormat.format(current.high, symbol: false)}  '
                        'L ${MoneyFormat.format(current.low, symbol: false)}',
                        maxLines: 1,
                        overflow: TextOverflow.fade,
                        softWrap: false,
                        style: muted.tabular,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: _ltpWidth,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FlashingPrice(
                    key: ValueKey('ltp-$symbol'),
                    quote: quote,
                    style: numberStyle?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              SizedBox(
                width: _changeWidth,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: QuoteChange(
                    quote: quote,
                    format: QuoteChangeFormat.amount,
                    style: numberStyle,
                  ),
                ),
              ),
              SizedBox(
                width: _percentWidth,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: QuoteChange(
                    quote: quote,
                    format: QuoteChangeFormat.percent,
                    style: numberStyle,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Advancers vs decliners across the market, as counts and a ratio bar.
/// Recomputed once per price flush, not once per tick.
class MarketBreadthBar extends StatelessWidget {
  const MarketBreadthBar({super.key, required this.quotes});

  final QuoteStore quotes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MarketColors.of(context);
    return ValueListenableBuilder<int>(
      valueListenable: quotes.revision,
      builder: (context, _, _) {
        var advancing = 0;
        var declining = 0;
        for (final symbol in quotes.symbols) {
          final change = quotes.displayed(symbol).change;
          if (change.isPositive) advancing++;
          if (change.isNegative) declining++;
        }
        final unchanged = quotes.symbols.length - advancing - declining;
        final label = theme.textTheme.bodySmall.tabular;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('▲ $advancing advancing', style: label.copyWith(color: colors.gain)),
                  const SizedBox(width: 12),
                  Text('▼ $declining declining', style: label.copyWith(color: colors.loss)),
                  const Spacer(),
                  Text('$unchanged unchanged', style: label.copyWith(color: colors.neutral)),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: SizedBox(
                  height: 4,
                  child: Row(
                    children: [
                      if (advancing > 0) Expanded(flex: advancing, child: ColoredBox(color: colors.gain)),
                      if (unchanged > 0) Expanded(flex: unchanged, child: ColoredBox(color: colors.neutral)),
                      if (declining > 0) Expanded(flex: declining, child: ColoredBox(color: colors.loss)),
                    ],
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
