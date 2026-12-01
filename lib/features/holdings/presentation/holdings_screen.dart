import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/app/app_services.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/money_format.dart';
import 'package:trading_app/core/money/percent.dart';
import 'package:trading_app/core/theme/market_colors.dart';
import 'package:trading_app/core/theme/numeric_text.dart';
import 'package:trading_app/core/widgets/empty_state.dart';
import 'package:trading_app/features/holdings/domain/holdings_sort.dart';
import 'package:trading_app/features/holdings/domain/portfolio_summary.dart';
import 'package:trading_app/features/market/application/quote_store.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/market/presentation/widgets/feed_status_button.dart';
import 'package:trading_app/features/market/presentation/widgets/flashing_price.dart';
import 'package:trading_app/features/trading/domain/holding.dart';
import 'package:trading_app/features/trading/presentation/order_ticket_screen.dart';

/// Portfolio view: live totals at the top, then every position with live
/// LTP and P&L, sortable by P&L, symbol or current value.
class HoldingsScreen extends StatefulWidget {
  const HoldingsScreen({super.key});

  @override
  State<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends State<HoldingsScreen> {
  HoldingsSort _sort = HoldingsSort.initial;

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    // Rebuilds when holdings change (an order fills), not on price ticks.
    return ListenableBuilder(
      listenable: services.portfolio,
      builder: (context, _) {
        final portfolio = services.portfolio.portfolio;
        final holdings = portfolio.holdings.values.toList(growable: false);
        return Scaffold(
          appBar: AppBar(
            title: const Text('Holdings'),
            actions: const [FeedStatusButton(), SizedBox(width: 8)],
          ),
          body: Column(
            children: [
              HoldingsSummaryCard(
                quotes: services.quotes,
                holdings: holdings,
                cash: portfolio.cash,
              ),
              if (holdings.isEmpty)
                Expanded(
                  child: EmptyState(
                    icon: Icons.pie_chart_outline,
                    title: 'No holdings yet',
                    message: 'Buy a stock from your watchlist or the market overview '
                        'and it will appear here with live P&L.',
                    actionLabel: 'Go to watchlist',
                    onAction: () => services.currentTab.value = HomeTab.watchlist,
                  ),
                )
              else ...[
                _SortBar(
                  count: holdings.length,
                  sort: _sort,
                  onChanged: (sort) => setState(() => _sort = sort),
                ),
                const Divider(height: 1),
                Expanded(
                  child: HoldingsList(
                    quotes: services.quotes,
                    holdings: holdings,
                    sort: _sort,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Total invested, current value and total P&L. Recomputed once per price
/// flush from the same displayed quotes the rows use, so the total always
/// equals the sum of the rows on screen.
class HoldingsSummaryCard extends StatelessWidget {
  const HoldingsSummaryCard({
    super.key,
    required this.quotes,
    required this.holdings,
    required this.cash,
  });

  final QuoteStore quotes;
  final List<Holding> holdings;
  final Money cash;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MarketColors.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ValueListenableBuilder<int>(
          valueListenable: quotes.revision,
          builder: (context, _, _) {
            final summary = PortfolioSummary.of(holdings, (s) => quotes.displayed(s).ltp);
            final pnlColor = colors.forAmount(summary.pnl);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _Figure(
                        label: 'Invested',
                        value: MoneyFormat.format(summary.invested),
                        valueKey: const Key('summary-invested'),
                      ),
                    ),
                    Expanded(
                      child: _Figure(
                        label: 'Current value',
                        value: MoneyFormat.format(summary.currentValue),
                        valueKey: const Key('summary-current'),
                        alignEnd: true,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(child: Text('Total P&L', style: theme.textTheme.titleSmall)),
                    Text(
                      MoneyFormat.format(summary.pnl, signed: true),
                      key: const Key('summary-pnl'),
                      style: theme.textTheme.titleLarge.tabular.copyWith(
                        color: pnlColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        MoneyFormat.percent(summary.pnlPercent),
                        key: const Key('summary-pnl-percent'),
                        style: theme.textTheme.bodyMedium.tabular.copyWith(color: pnlColor),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: Text('Available cash', style: muted)),
                    Text(
                      MoneyFormat.format(cash),
                      key: const Key('summary-cash'),
                      style: muted.tabular,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({
    required this.label,
    required this.value,
    required this.valueKey,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final Key valueKey;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 2),
        Text(value, key: valueKey, style: theme.textTheme.titleMedium.tabular),
      ],
    );
  }
}

class _SortBar extends StatelessWidget {
  const _SortBar({required this.count, required this.sort, required this.onChanged});

  final int count;
  final HoldingsSort sort;
  final ValueChanged<HoldingsSort> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 4, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$count ${count == 1 ? 'holding' : 'holdings'}',
              style: theme.textTheme.titleSmall,
            ),
          ),
          PopupMenuButton<HoldingsSortField>(
            key: const Key('sort-field'),
            tooltip: 'Sort by',
            initialValue: sort.field,
            onSelected: (field) => onChanged(HoldingsSort.byField(field)),
            itemBuilder: (_) => [
              for (final field in HoldingsSortField.values)
                PopupMenuItem(value: field, child: Text(field.label)),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.sort, size: 18),
                  const SizedBox(width: 6),
                  Text('Sort: ${sort.field.label}', style: theme.textTheme.labelLarge),
                ],
              ),
            ),
          ),
          IconButton(
            key: const Key('sort-direction'),
            tooltip: sort.descending ? 'Descending' : 'Ascending',
            onPressed: () => onChanged(sort.reversed()),
            icon: Icon(sort.descending ? Icons.arrow_downward : Icons.arrow_upward, size: 20),
          ),
        ],
      ),
    );
  }
}

/// The positions, in live sort order.
///
/// The list listens to the price flush counter only to recompute the
/// *order*; it calls setState only when that order actually changes (for
/// example a row crossing from loss to gain under "P&L"). Rows update their
/// own numbers from their own quote, and because rows are keyed by symbol,
/// a re-sort moves existing rows rather than rebuilding them.
class HoldingsList extends StatefulWidget {
  const HoldingsList({
    super.key,
    required this.quotes,
    required this.holdings,
    required this.sort,
  });

  final QuoteStore quotes;
  final List<Holding> holdings;
  final HoldingsSort sort;

  @override
  State<HoldingsList> createState() => _HoldingsListState();
}

class _HoldingsListState extends State<HoldingsList> {
  late List<Holding> _ordered;

  @override
  void initState() {
    super.initState();
    _ordered = _sorted();
    widget.quotes.revision.addListener(_onPrices);
  }

  @override
  void didUpdateWidget(covariant HoldingsList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quotes != widget.quotes) {
      oldWidget.quotes.revision.removeListener(_onPrices);
      widget.quotes.revision.addListener(_onPrices);
    }
    _ordered = _sorted();
  }

  @override
  void dispose() {
    widget.quotes.revision.removeListener(_onPrices);
    super.dispose();
  }

  List<Holding> _sorted() =>
      widget.sort.apply(widget.holdings, (symbol) => widget.quotes.displayed(symbol).ltp);

  void _onPrices() {
    final next = _sorted();
    final unchanged = listEquals(
      [for (final h in next) h.symbol],
      [for (final h in _ordered) h.symbol],
    );
    if (!unchanged) setState(() => _ordered = next);
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      key: const PageStorageKey('holdings-list'),
      itemCount: _ordered.length,
      // Lets the sliver find a row's new index after a re-sort so its
      // element and state are kept instead of rebuilt.
      findChildIndexCallback: (key) {
        if (key is! ValueKey<String>) return null;
        final index = _ordered.indexWhere((h) => 'holding-${h.symbol}' == key.value);
        return index < 0 ? null : index;
      },
      itemBuilder: (context, index) {
        final holding = _ordered[index];
        return Column(
          key: ValueKey<String>('holding-${holding.symbol}'),
          mainAxisSize: MainAxisSize.min,
          children: [
            HoldingRow(
              holding: holding,
              quote: widget.quotes.listenable(holding.symbol),
              onTap: () => OrderTicketScreen.open(context, holding.symbol),
            ),
            const Divider(height: 1, indent: 16),
          ],
        );
      },
    );
  }
}

/// One position: symbol, quantity, average cost, LTP, current value and
/// P&L (₹ and %). Rebuilds only when its own instrument ticks.
class HoldingRow extends StatelessWidget {
  const HoldingRow({
    super.key,
    required this.holding,
    required this.quote,
    this.onTap,
  });

  final Holding holding;
  final ValueListenable<Quote> quote;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MarketColors.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final symbol = holding.symbol;

    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: ValueListenableBuilder<Quote>(
            valueListenable: quote,
            builder: (context, current, _) {
              final ltp = current.ltp;
              final pnl = holding.pnl(ltp);
              final Percent pnlPercent = holding.pnlPercent(ltp);
              final pnlColor = colors.forAmount(pnl);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          symbol,
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        MoneyFormat.format(pnl, signed: true),
                        key: ValueKey('pnl-$symbol'),
                        style: theme.textTheme.titleSmall.tabular.copyWith(
                          color: pnlColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Qty ${MoneyFormat.quantity(holding.quantity)} · '
                          'Avg ${MoneyFormat.format(holding.averageCost)}',
                          style: muted.tabular,
                        ),
                      ),
                      Text(
                        MoneyFormat.percent(pnlPercent),
                        key: ValueKey('pnl-percent-$symbol'),
                        style: theme.textTheme.bodySmall.tabular.copyWith(color: pnlColor),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text('LTP', style: muted),
                      FlashingPrice(quote: quote, showCurrencySymbol: true, style: theme.textTheme.bodySmall),
                      const Spacer(),
                      Text(
                        'Value ${MoneyFormat.format(holding.currentValue(ltp))}',
                        key: ValueKey('value-$symbol'),
                        style: muted.tabular,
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
