import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/money_format.dart';
import 'package:trading_app/core/theme/market_colors.dart';
import 'package:trading_app/core/theme/numeric_text.dart';
import 'package:trading_app/features/market/application/quote_store.dart';
import 'package:trading_app/features/market/domain/market_index.dart';

/// Header strip with the simulated indices, updated once per price flush.
class MarketIndexStrip extends StatelessWidget {
  const MarketIndexStrip({super.key, required this.quotes});

  final QuoteStore quotes;

  @override
  Widget build(BuildContext context) {
    final border = Theme.of(context).colorScheme.outlineVariant;
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: border, width: 0.6))),
      child: RepaintBoundary(
        child: ValueListenableBuilder<int>(
          valueListenable: quotes.revision,
          builder: (context, _, _) => IntrinsicHeight(
            child: Row(
              children: [
                for (final (i, index) in MarketIndex.all.indexed) ...[
                  if (i > 0) VerticalDivider(width: 1, thickness: 0.6, color: border),
                  Expanded(
                    child: _IndexCell(
                      name: index.name,
                      level: index.levelOf(
                        ltpOf: (s) => quotes.displayed(s).ltp,
                        previousCloseOf: (s) => quotes.displayed(s).previousClose,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IndexCell extends StatelessWidget {
  const _IndexCell({required this.name, required this.level});

  final String name;
  final IndexLevel level;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final change = Money.paise(level.changeHundredths); // hundredths format like paise
    final color = MarketColors.of(context).forAmount(change);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              letterSpacing: 0.6,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 6,
            children: [
              Text(
                MoneyFormat.format(Money.paise(level.levelHundredths), symbol: false),
                style: theme.textTheme.titleSmall.tabular.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                '${MoneyFormat.format(change, symbol: false, signed: true)} '
                '(${MoneyFormat.percent(level.changePercent)})',
                style: theme.textTheme.bodySmall.tabular.copyWith(color: color),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
