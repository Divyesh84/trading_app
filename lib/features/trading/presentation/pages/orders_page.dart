import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/shared/widgets/empty_state.dart';
import 'package:trading_app/core/shared/widgets/sheet_layout.dart';
import 'package:trading_app/core/theme/market_colors.dart';
import 'package:trading_app/core/theme/numeric_text.dart';
import 'package:trading_app/core/utils/money_format.dart';
import 'package:trading_app/core/utils/time_format.dart';
import 'package:trading_app/features/home/presentation/home_tab.dart';
import 'package:trading_app/features/market/presentation/widgets/feed_status_button.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/presentation/bloc/portfolio_bloc.dart';
import 'package:trading_app/features/trading/presentation/pages/order_ticket_page.dart';
import 'package:trading_app/features/trading/presentation/widgets/trade_fab.dart';

// Keys for finding these widgets in tests.
const ValueKey<String> walletBalanceKey = ValueKey('wallet-balance');

/// Order history (persisted), newest first, with the wallet balance.
class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PortfolioBloc, Portfolio>(
      builder: (context, portfolio) {
        final orders = portfolio.orders;
        final theme = Theme.of(context);
        final muted = theme.colorScheme.onSurfaceVariant;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Orders'),
            actions: const [FeedStatusButton(), SizedBox(width: 4)],
          ),
          floatingActionButton: const TradeFab(),
          body: SheetLayout(
            header: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
              child: Card(
                // White panel on the tinted page header.
                color: theme.colorScheme.surface,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Icon(Icons.account_balance_wallet_outlined, size: 20, color: muted),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Available balance',
                          style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                        ),
                      ),
                      Text(
                        MoneyFormat.format(portfolio.cash),
                        key: walletBalanceKey,
                        style: theme.textTheme.titleMedium.tabular.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            child: orders.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No orders yet',
                    message: 'Orders you place from the Buy/Sell ticket are listed here.',
                    actionLabel: 'Browse markets',
                    onAction: () => context.go(HomeTab.market.route),
                  )
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                        child: Row(
                          children: [
                            Text(
                              'Executed orders (${orders.length})',
                              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child: ListView.separated(
                          key: const PageStorageKey('orders-list'),
                          padding: const EdgeInsets.only(bottom: TradeFab.clearance),
                          itemCount: orders.length,
                          separatorBuilder: (_, _) => const Divider(height: 1, indent: 16),
                          itemBuilder: (context, index) => _OrderTile(order: orders[index]),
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

/// Three lines, broker-app style:
///   [BUY] Qty. 10                        14:05:09 · 1 Dec 2026
///   ICICIBANK                                     Avg. 1,406.80
///   Value ₹14,068.00 · Realised +₹12.00              COMPLETE
class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MarketColors.of(context);
    final sideColor = order.side == OrderSide.buy ? colors.buy : colors.sell;
    final muted = theme.textTheme.bodySmall.tabular.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final realized = order.realizedPnl;

    return InkWell(
      onTap: () => OrderTicketPage.open(context, order.symbol, side: order.side),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _Tag(label: order.side.label, color: sideColor),
                const SizedBox(width: 8),
                Text('Qty. ${MoneyFormat.quantity(order.quantity)}', style: muted),
                const SizedBox(width: 12),
                // The timestamp gives way on narrow screens / large text
                // instead of overflowing the row.
                Expanded(
                  child: Text(
                    '${TimeFormat.time(order.placedAt)} · ${TimeFormat.date(order.placedAt)}',
                    style: muted,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    order.symbol,
                    style: theme.textTheme.titleSmall?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  'Avg. ${MoneyFormat.format(order.price, symbol: false)}',
                  style: theme.textTheme.bodyMedium.tabular.copyWith(fontWeight: FontWeight.w500),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: 'Value ${MoneyFormat.format(order.value)}',
                      children: [
                        if (realized != null)
                          TextSpan(
                            text: ' · Realised ${MoneyFormat.format(realized, signed: true)}',
                            style: TextStyle(color: colors.forAmount(realized)),
                          ),
                      ],
                    ),
                    style: muted,
                  ),
                ),
                _Tag(label: 'COMPLETE', color: colors.gain),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.color});

  final String label;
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
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
        ),
      ),
    );
  }
}
