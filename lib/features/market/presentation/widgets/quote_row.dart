import 'package:material_ui/material_ui.dart';

import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/features/market/domain/stock.dart';
import 'package:trading_app/features/market/presentation/widgets/flashing_price.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_change.dart';

/// A watchlist-style row: symbol and name on the left; live LTP and day
/// change on the right.
///
/// The row itself is built once. Only its two live cells listen to the
/// quote, and the [RepaintBoundary] keeps their flashes from repainting
/// neighbouring rows.
class QuoteRow extends StatelessWidget {
  const QuoteRow({
    super.key,
    required this.symbol,
    this.onTap,
    this.trailing,
  });

  final String symbol;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final quote = AppScope.of(context).quotes.listenable(symbol);
    final stock = StockUniverse.bySymbol(symbol);
    final theme = Theme.of(context);
    final trailingWidget = trailing;

    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 10, trailingWidget == null ? 16 : 4, 10),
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
                    Text(
                      stock.name,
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
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: QuoteChange(
                      key: ValueKey('change-$symbol'),
                      quote: quote,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              if (trailingWidget != null) ...[
                const SizedBox(width: 4),
                trailingWidget,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
