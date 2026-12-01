import 'package:material_ui/material_ui.dart';

import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/app/app_services.dart';
import 'package:trading_app/core/money/money_format.dart';
import 'package:trading_app/core/theme/market_colors.dart';
import 'package:trading_app/core/theme/numeric_text.dart';
import 'package:trading_app/core/util/time_format.dart';
import 'package:trading_app/core/widgets/empty_state.dart';
import 'package:trading_app/features/market/presentation/widgets/feed_status_button.dart';
import 'package:trading_app/features/trading/domain/order.dart';
import 'package:trading_app/features/trading/presentation/order_ticket_screen.dart';

/// Order history (persisted), newest first, with the wallet balance.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    return ListenableBuilder(
      listenable: services.portfolio,
      builder: (context, _) {
        final portfolio = services.portfolio.portfolio;
        final orders = portfolio.orders;
        final theme = Theme.of(context);
        return Scaffold(
          appBar: AppBar(
            title: const Text('Orders'),
            actions: const [FeedStatusButton(), SizedBox(width: 8)],
          ),
          body: Column(
            children: [
              ListTile(
                dense: true,
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: const Text('Wallet balance'),
                trailing: Text(
                  MoneyFormat.format(portfolio.cash),
                  key: const Key('wallet-balance'),
                  style: theme.textTheme.titleMedium.tabular,
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: orders.isEmpty
                    ? EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'No orders yet',
                        message: 'Orders you place from the Buy/Sell ticket are listed here.',
                        actionLabel: 'Browse markets',
                        onAction: () => services.currentTab.value = HomeTab.market,
                      )
                    : ListView.separated(
                        key: const PageStorageKey('orders-list'),
                        itemCount: orders.length,
                        separatorBuilder: (_, _) => const Divider(height: 1, indent: 16),
                        itemBuilder: (context, index) => _OrderTile(order: orders[index]),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MarketColors.of(context);
    final sideColor = order.side == OrderSide.buy ? colors.gain : colors.loss;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final realized = order.realizedPnl;

    return InkWell(
      onTap: () => OrderTicketScreen.open(context, order.symbol, side: order.side),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 44,
              padding: const EdgeInsets.symmetric(vertical: 3),
              decoration: BoxDecoration(
                color: sideColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                order.side.label,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: sideColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.symbol,
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${MoneyFormat.quantity(order.quantity)} @ ${MoneyFormat.format(order.price)}',
                    style: muted.tabular,
                  ),
                  if (realized != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Realised ${MoneyFormat.format(realized, signed: true)}',
                      style: theme.textTheme.bodySmall.tabular.copyWith(
                        color: colors.forAmount(realized),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  MoneyFormat.format(order.value),
                  style: theme.textTheme.bodyMedium.tabular.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${TimeFormat.time(order.placedAt)} · ${TimeFormat.date(order.placedAt)}',
                  style: muted.tabular,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
