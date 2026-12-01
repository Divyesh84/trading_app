import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/utils/money_format.dart';
import 'package:trading_app/core/theme/market_colors.dart';
import 'package:trading_app/core/theme/numeric_text.dart';
import 'package:trading_app/features/market/domain/quote.dart';

enum QuoteChangeFormat {
  /// `+12.35 (+0.83%)`
  both,

  /// `+12.35`
  amount,

  /// `+0.83%`
  percent,
}

/// Day change vs previous close, coloured by sign. Rebuilds only when this
/// instrument's quote changes.
class QuoteChange extends StatelessWidget {
  const QuoteChange({
    super.key,
    required this.quote,
    this.format = QuoteChangeFormat.both,
    this.style,
    this.colored = true,
  });

  final ValueListenable<Quote> quote;
  final QuoteChangeFormat format;
  final TextStyle? style;

  /// Green/red by sign. When false the [style]'s own colour is used (broker
  /// watchlists colour the LTP and keep the change line neutral).
  final bool colored;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Quote>(
      valueListenable: quote,
      builder: (context, current, _) {
        final amount = MoneyFormat.format(current.change, symbol: false, signed: true);
        final percent = MoneyFormat.percent(current.changePercent);
        return Text(
          switch (format) {
            QuoteChangeFormat.both => '$amount ($percent)',
            QuoteChangeFormat.amount => amount,
            QuoteChangeFormat.percent => percent,
          },
          style: style.tabular.copyWith(
            color: colored ? MarketColors.of(context).forAmount(current.change) : style?.color,
          ),
          maxLines: 1,
          softWrap: false,
        );
      },
    );
  }
}
