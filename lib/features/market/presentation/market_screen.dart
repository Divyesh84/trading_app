import 'package:flutter/foundation.dart';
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
import 'package:trading_app/features/market/presentation/widgets/market_index_strip.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_change.dart';
import 'package:trading_app/features/trading/presentation/order_ticket_screen.dart';

// Fixed column widths keep numbers aligned down the table; with tabular
// figures the digits don't shift as prices change.
const double _ltpWidth = 92;
const double _changeWidth = 70;
const double _percentWidth = 72;

/// Market overview: every instrument with live LTP, change, change % and
/// where the price sits in the day's range.
class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final quotes = AppScope.of(context).quotes;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Markets'),
        actions: const [FeedStatusButton(), SizedBox(width: 4)],
      ),
      body: Column(
        children: [
          MarketIndexStrip(quotes: quotes),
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
      fontWeight: FontWeight.w600,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Row(
        children: [
          Expanded(child: Text('INSTRUMENT', style: style)),
          SizedBox(width: _ltpWidth, child: Text('LTP', style: style, textAlign: TextAlign.end)),
          SizedBox(width: _changeWidth, child: Text('CHG', style: style, textAlign: TextAlign.end)),
          SizedBox(width: _percentWidth, child: Text('CHG %', style: style, textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}

/// One instrument in the market table. The static parts are built once;
/// the LTP, change, change % and day-range cells each listen to this
/// instrument's quote only.
class MarketRow extends StatelessWidget {
  const MarketRow({super.key, required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    final quote = AppScope.of(context).quotes.listenable(symbol);
    final theme = Theme.of(context);
    final numberStyle = theme.textTheme.bodyMedium;

    return RepaintBoundary(
      child: InkWell(
        onTap: () => OrderTicketScreen.open(context, symbol),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      symbol,
                      style: theme.textTheme.titleSmall?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 7),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 170),
                      child: DayRangeBar(quote: quote),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: _ltpWidth,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FlashingPrice(
                    key: ValueKey('ltp-$symbol'),
                    quote: quote,
                    colorByChange: true,
                    style: numberStyle?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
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
                  child: _PercentChip(quote: quote),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Day's change % on a tinted pill, so direction reads at a glance.
class _PercentChip extends StatelessWidget {
  const _PercentChip({required this.quote});

  final ValueListenable<Quote> quote;

  @override
  Widget build(BuildContext context) {
    final colors = MarketColors.of(context);
    final style = Theme.of(context).textTheme.labelMedium;
    return ValueListenableBuilder<Quote>(
      valueListenable: quote,
      builder: (context, current, _) {
        final color = colors.forAmount(current.change);
        return DecoratedBox(
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: Text(
              MoneyFormat.percent(current.changePercent),
              maxLines: 1,
              softWrap: false,
              style: style.tabular.copyWith(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        );
      },
    );
  }
}

/// Day low → high track with a dot at the LTP, plus the low/high values.
class DayRangeBar extends StatelessWidget {
  const DayRangeBar({super.key, required this.quote});

  final ValueListenable<Quote> quote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MarketColors.of(context);
    final labelStyle = theme.textTheme.labelSmall.tabular.copyWith(
      fontSize: 10.5,
      color: theme.colorScheme.onSurfaceVariant,
    );
    return ValueListenableBuilder<Quote>(
      valueListenable: quote,
      builder: (context, current, _) {
        final range = current.high.paise - current.low.paise;
        // Geometry only: where the dot sits along the track.
        final position = range == 0 ? 0.5 : (current.ltp.paise - current.low.paise) / range;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 6,
              child: LayoutBuilder(
                builder: (context, constraints) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 2,
                      height: 2,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.outlineVariant,
                          borderRadius: BorderRadius.circular(1),
                        ),
                      ),
                    ),
                    Positioned(
                      left: (constraints.maxWidth - 6) * position,
                      top: 0,
                      width: 6,
                      height: 6,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.forAmount(current.change),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text('L ${MoneyFormat.format(current.low, symbol: false)}', style: labelStyle),
                const Spacer(),
                Text('H ${MoneyFormat.format(current.high, symbol: false)}', style: labelStyle),
              ],
            ),
          ],
        );
      },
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
        final label = theme.textTheme.bodySmall.tabular.copyWith(fontWeight: FontWeight.w500);
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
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
