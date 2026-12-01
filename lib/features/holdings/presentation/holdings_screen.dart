import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/app/app_services.dart';
import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/core/utils/money_format.dart';
import 'package:trading_app/core/shared/entities/percent.dart';
import 'package:trading_app/core/theme/market_colors.dart';
import 'package:trading_app/core/theme/numeric_text.dart';
import 'package:trading_app/core/shared/widgets/empty_state.dart';
import 'package:trading_app/core/shared/widgets/sheet_layout.dart';
import 'package:trading_app/features/holdings/domain/holdings_sort.dart';
import 'package:trading_app/features/holdings/domain/portfolio_summary.dart';
import 'package:trading_app/features/market/application/quote_store.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/market/presentation/widgets/feed_status_button.dart';
import 'package:trading_app/features/market/presentation/widgets/flashing_price.dart';
import 'package:trading_app/features/trading/domain/holding.dart';
import 'package:trading_app/features/trading/presentation/order_ticket_screen.dart';
import 'package:trading_app/features/trading/presentation/widgets/trade_fab.dart';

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
            actions: const [FeedStatusButton(), SizedBox(width: 4)],
          ),
          floatingActionButton: const TradeFab(),
          body: SheetLayout(
            header: HoldingsSummaryCard(
              quotes: services.quotes,
              holdings: holdings,
              cash: portfolio.cash,
            ),
            child: holdings.isEmpty
                ? EmptyState(
                    icon: Icons.work_outline,
                    title: 'No holdings yet',
                    message: 'Buy a stock from your watchlist or the market overview '
                        'and it will appear here with live P&L.',
                    actionLabel: 'Go to watchlist',
                    onAction: () => services.currentTab.value = HomeTab.watchlist,
                  )
                : Column(
                    children: [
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
                  ),
          ),
        );
      },
    );
  }
}

/// Invested, current value and total P&L. Recomputed once per price flush
/// from the same displayed quotes the rows use, so the total always equals
/// the sum of the rows on screen.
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

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
      child: Card(
        // White panel on the tinted page header.
        color: theme.colorScheme.surface,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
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
                          label: 'Current',
                          value: MoneyFormat.format(summary.currentValue),
                          valueKey: const Key('summary-current'),
                          alignEnd: true,
                        ),
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          'Total P&L',
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        MoneyFormat.format(summary.pnl, signed: true),
                        key: const Key('summary-pnl'),
                        style: theme.textTheme.titleLarge.tabular.copyWith(
                          color: pnlColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      PercentPill(
                        key: const Key('summary-pnl-percent'),
                        percent: summary.pnlPercent,
                        color: pnlColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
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
      ),
    );
  }
}

/// A percentage on a tinted pill.
class PercentPill extends StatelessWidget {
  const PercentPill({super.key, required this.percent, required this.color});

  final Percent percent;
  final Color color;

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
          MoneyFormat.percent(percent),
          style: Theme.of(context).textTheme.labelMedium.tabular.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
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
        const SizedBox(height: 3),
        Text(
          value,
          key: valueKey,
          style: theme.textTheme.titleMedium.tabular.copyWith(fontWeight: FontWeight.w600),
        ),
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
    final muted = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$count ${count == 1 ? 'holding' : 'holdings'}',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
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
                  Icon(Icons.sort, size: 18, color: muted),
                  const SizedBox(width: 6),
                  Text(
                    sort.field.label,
                    style: theme.textTheme.labelLarge?.copyWith(color: muted),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            key: const Key('sort-direction'),
            tooltip: sort.descending ? 'Descending' : 'Ascending',
            onPressed: () => onChanged(sort.reversed()),
            icon: Icon(
              sort.descending ? Icons.arrow_downward : Icons.arrow_upward,
              size: 18,
              color: muted,
            ),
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
      padding: const EdgeInsets.only(bottom: TradeFab.clearance),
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

/// One position, broker-app style:
///   Qty. 10 · Avg. 3,145.60                              +0.64%
///   TCS                                               +₹200.00
///   Cur. val ₹31,656.00                         LTP 3,165.60
/// Rebuilds only when its own instrument ticks.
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
    final muted = theme.textTheme.bodySmall.tabular.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final symbol = holding.symbol;

    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: ValueListenableBuilder<Quote>(
            valueListenable: quote,
            builder: (context, current, _) {
              final ltp = current.ltp;
              final pnl = holding.pnl(ltp);
              final pnlColor = colors.forAmount(pnl);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Qty. ${MoneyFormat.quantity(holding.quantity)} · '
                          'Avg. ${MoneyFormat.format(holding.averageCost, symbol: false)}',
                          style: muted,
                        ),
                      ),
                      Text(
                        MoneyFormat.percent(holding.pnlPercent(ltp)),
                        key: ValueKey('pnl-percent-$symbol'),
                        style: theme.textTheme.bodySmall.tabular.copyWith(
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
                          symbol,
                          style: theme.textTheme.titleSmall?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        MoneyFormat.format(pnl, signed: true),
                        key: ValueKey('pnl-$symbol'),
                        style: theme.textTheme.titleSmall.tabular.copyWith(
                          fontSize: 15,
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
                          'Cur. val ${MoneyFormat.format(holding.currentValue(ltp))}',
                          key: ValueKey('value-$symbol'),
                          style: muted,
                        ),
                      ),
                      Text('LTP', style: muted),
                      FlashingPrice(quote: quote, style: muted),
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
