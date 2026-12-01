import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/utils/money_format.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/market/presentation/widgets/flashing_price.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_builder.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_change.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/presentation/bloc/portfolio_bloc.dart';

/// A watchlist row in the broker-app style: symbol over exchange and name
/// on the left; LTP (coloured by the day's change) over the change line on
/// the right; a small badge when the stock is held.
///
/// The row itself is built once. Only its price column listens to the
/// stock's quote (through a [QuoteBuilder]), and the [RepaintBoundary]
/// keeps its flashes from repainting neighbouring rows.
class QuoteRow extends StatelessWidget {
  const QuoteRow({required this.symbol, this.onTap, super.key});

  final String symbol;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final stock = StockUniverse.bySymbol(symbol);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final emphasis = theme.textTheme.titleSmall?.copyWith(fontSize: 15, fontWeight: FontWeight.w600);

    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(symbol, style: emphasis),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const ExchangeTag(),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            stock.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: muted,
                          ),
                        ),
                        _HeldBadge(symbol: symbol),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              QuoteBuilder(
                symbol: symbol,
                builder: (context, quote) => Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FlashingPrice(
                      key: ValueKey('ltp-$symbol'),
                      quote: quote,
                      colorByChange: true,
                      style: emphasis,
                    ),
                    const SizedBox(height: 3),
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: QuoteChange(
                        key: ValueKey('change-$symbol'),
                        quote: quote,
                        colored: false,
                        style: muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The small "NSE" label shown under symbols.
class ExchangeTag extends StatelessWidget {
  const ExchangeTag({super.key, this.label = 'NSE'});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            fontSize: 9.5,
            letterSpacing: 0.4,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// Briefcase + quantity when the stock is in the portfolio. Rebuilds only
/// when the quantity held of this stock changes, never on price ticks.
class _HeldBadge extends StatelessWidget {
  const _HeldBadge({required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<PortfolioBloc, Portfolio, int>(
      selector: (portfolio) => portfolio.heldQuantity(symbol),
      builder: (context, held) {
        if (held == 0) {
          return const SizedBox.shrink();
        }
        final color = Theme.of(context).colorScheme.primary;
        return Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.work_outline, size: 12, color: color),
              const SizedBox(width: 3),
              Text(
                MoneyFormat.quantity(held),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
              ),
            ],
          ),
        );
      },
    );
  }
}
