import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/core/money/money_format.dart';
import 'package:trading_app/core/theme/market_colors.dart';
import 'package:trading_app/core/theme/numeric_text.dart';
import 'package:trading_app/core/widgets/sheet_layout.dart';
import 'package:trading_app/features/market/application/quote_store.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/market/domain/stock.dart';
import 'package:trading_app/features/market/presentation/widgets/feed_status_button.dart';
import 'package:trading_app/features/market/presentation/widgets/flashing_price.dart';
import 'package:trading_app/features/market/presentation/widgets/market_index_strip.dart';
import 'package:trading_app/features/trading/presentation/order_ticket_screen.dart';

/// Market overview: index cards, market breadth, today's top movers, then
/// every instrument with its live price and day change.
///
/// Each row has one clear hierarchy: a large neutral LTP (which flashes
/// green/red on every tick), with the change and change % together in a
/// small coloured pill underneath, so the price never competes with the
/// numbers that describe it.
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
      body: SheetLayout(
        header: MarketIndexCards(quotes: quotes),
        child: CustomScrollView(
          key: const PageStorageKey<String>('market-scroll'),
          slivers: [
            const SliverToBoxAdapter(child: SizedBox(height: 4)),
            SliverToBoxAdapter(child: MarketBreadthCard(quotes: quotes)),
            SliverToBoxAdapter(child: TopMoversCard(quotes: quotes)),
            SliverToBoxAdapter(
              child: _SectionLabel(
                title: 'ALL STOCKS',
                trailing: '${StockUniverse.all.length} · NSE',
              ),
            ),
            SliverList.separated(
              itemCount: StockUniverse.all.length,
              separatorBuilder: (_, _) => const Divider(height: 1, indent: 16, endIndent: 16),
              itemBuilder: (context, index) {
                final symbol = StockUniverse.all[index].symbol;
                return MarketRow(key: ValueKey(symbol), symbol: symbol);
              },
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      letterSpacing: 0.8,
      fontWeight: FontWeight.w600,
    );
    final trailingText = trailing;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        children: [
          Expanded(child: Text(title, style: style)),
          if (trailingText != null) Text(trailingText, style: style),
        ],
      ),
    );
  }
}

/// One instrument. The static parts (symbol, name) are built once; only the
/// LTP cell and the change pill listen to this instrument's quote, so a
/// tick elsewhere never rebuilds this row.
class MarketRow extends StatelessWidget {
  const MarketRow({super.key, required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    final quote = AppScope.of(context).quotes.listenable(symbol);
    final theme = Theme.of(context);

    return RepaintBoundary(
      child: InkWell(
        onTap: () => OrderTicketScreen.open(context, symbol),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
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
                    const SizedBox(height: 4),
                    Text(
                      StockUniverse.bySymbol(symbol).name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FlashingPrice(
                    key: ValueKey('ltp-$symbol'),
                    quote: quote,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: ChangePill(quote: quote),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `▲ 20.50 · 1.38%` on a tinted pill: direction by arrow and colour, so the
/// numbers inside can stay unsigned and easy to read.
class ChangePill extends StatelessWidget {
  const ChangePill({super.key, required this.quote});

  final ValueListenable<Quote> quote;

  @override
  Widget build(BuildContext context) {
    final colors = MarketColors.of(context);
    final style = Theme.of(context).textTheme.labelMedium;
    return ValueListenableBuilder<Quote>(
      valueListenable: quote,
      builder: (context, current, _) => _Pill(
        text: MoneyFormat.arrowChange(current.change, current.changePercent),
        color: colors.forAmount(current.change),
        style: style,
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.color, this.style});

  final String text;
  final Color color;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          text,
          maxLines: 1,
          softWrap: false,
          style: style.tabular.copyWith(color: color, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// Advancers vs decliners as one proportional bar with a legend underneath.
/// Recomputed once per price flush, not once per tick.
class MarketBreadthCard extends StatelessWidget {
  const MarketBreadthCard({super.key, required this.quotes});

  final QuoteStore quotes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MarketColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: ValueListenableBuilder<int>(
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
              final legend = theme.textTheme.bodySmall.tabular.copyWith(fontWeight: FontWeight.w600);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'MARKET BREADTH',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: SizedBox(
                      height: 6,
                      child: Row(
                        children: [
                          if (advancing > 0) Expanded(flex: advancing, child: ColoredBox(color: colors.gain)),
                          if (unchanged > 0)
                            Expanded(flex: unchanged, child: ColoredBox(color: theme.colorScheme.outlineVariant)),
                          if (declining > 0) Expanded(flex: declining, child: ColoredBox(color: colors.loss)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text('$advancing advancing', style: legend.copyWith(color: colors.gain)),
                      ),
                      Expanded(
                        child: Text(
                          '$unchanged unchanged',
                          textAlign: TextAlign.center,
                          style: legend.copyWith(color: colors.neutral),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '$declining declining',
                          textAlign: TextAlign.end,
                          style: legend.copyWith(color: colors.loss),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Today's biggest gainers and losers by change %, side by side.
/// Recomputed once per price flush; tapping one opens its ticket.
class TopMoversCard extends StatelessWidget {
  const TopMoversCard({super.key, required this.quotes, this.count = 3});

  final QuoteStore quotes;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = MarketColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: ValueListenableBuilder<int>(
            valueListenable: quotes.revision,
            builder: (context, _, _) {
              final all = [for (final s in quotes.symbols) quotes.displayed(s)]
                ..sort((a, b) {
                  final byPercent = b.changePercent.compareTo(a.changePercent);
                  return byPercent != 0 ? byPercent : a.symbol.compareTo(b.symbol);
                });
              final gainers = all.where((q) => q.change.isPositive).take(count).toList();
              final losers = all.reversed.where((q) => q.change.isNegative).take(count).toList();
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _MoversColumn(
                      title: 'TOP GAINERS',
                      quotes: gainers,
                      color: colors.gain,
                      emptyText: 'No gainers yet',
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: _MoversColumn(
                      title: 'TOP LOSERS',
                      quotes: losers,
                      color: colors.loss,
                      emptyText: 'No losers yet',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MoversColumn extends StatelessWidget {
  const _MoversColumn({
    required this.title,
    required this.quotes,
    required this.color,
    required this.emptyText,
  });

  final String title;
  final List<Quote> quotes;
  final Color color;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: theme.textTheme.labelSmall?.copyWith(
            color: muted,
            letterSpacing: 0.8,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        if (quotes.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(emptyText, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
          ),
        for (final quote in quotes)
          InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: () => OrderTicketScreen.open(context, quote.symbol),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          quote.symbol,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          MoneyFormat.format(quote.ltp, symbol: false),
                          style: theme.textTheme.bodySmall.tabular.copyWith(color: muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    MoneyFormat.percent(quote.changePercent),
                    style: theme.textTheme.bodyMedium.tabular.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
