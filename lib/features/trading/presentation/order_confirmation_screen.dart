import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/app/app_services.dart';
import 'package:trading_app/core/utils/money_format.dart';
import 'package:trading_app/core/theme/market_colors.dart';
import 'package:trading_app/core/theme/numeric_text.dart';
import 'package:trading_app/core/utils/time_format.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/presentation/bloc/portfolio_bloc.dart';

/// Shown after a successful order: what filled, at what price, and the
/// resulting wallet balance and position.
class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    // The portfolio after this order (and any placed since).
    final portfolio = context.watch<PortfolioBloc>().state;
    final holding = portfolio.holdings[order.symbol];
    final theme = Theme.of(context);
    final colors = MarketColors.of(context);
    final sideColor = order.side == OrderSide.buy ? colors.buy : colors.sell;
    final verb = order.side == OrderSide.buy ? 'Bought' : 'Sold';
    final realized = order.realizedPnl;

    return Scaffold(
      // A plain white page; the tinted header colour is for the main tabs.
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(title: const Text('Order executed')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(Icons.check_circle_rounded, size: 64, color: sideColor),
          const SizedBox(height: 12),
          Text(
            '$verb ${MoneyFormat.quantity(order.quantity)} ${order.symbol}',
            key: const Key('confirmation-title'),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'at ${MoneyFormat.format(order.price)} · ${TimeFormat.time(order.placedAt)}',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium.tabular.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  _DetailRow('Order ID', order.id),
                  _DetailRow('Side', order.side.label, valueColor: sideColor),
                  _DetailRow('Quantity', MoneyFormat.quantity(order.quantity)),
                  _DetailRow('Fill price (LTP at submit)', MoneyFormat.format(order.price)),
                  _DetailRow('Order value', MoneyFormat.format(order.value), emphasize: true),
                  if (realized != null)
                    _DetailRow(
                      'Realised P&L',
                      MoneyFormat.format(realized, signed: true),
                      valueColor: colors.forAmount(realized),
                    ),
                  const Divider(height: 16),
                  _DetailRow('Wallet balance', MoneyFormat.format(portfolio.cash)),
                  _DetailRow(
                    'Position',
                    holding == null
                        ? 'Closed'
                        : '${MoneyFormat.quantity(holding.quantity)} @ avg '
                            '${MoneyFormat.format(holding.averageCost)}',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    services.currentTab.value = HomeTab.holdings;
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                  child: const Text('View holdings'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value, {this.valueColor, this.emphasize = false});

  final String label;
  final String value;
  final Color? valueColor;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium.tabular.copyWith(
                color: valueColor,
                fontWeight: emphasize ? FontWeight.w600 : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
