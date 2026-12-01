import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/core/utils/money_format.dart';
import 'package:trading_app/features/market/domain/entities/price_tick.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_change.dart';

void main() {
  testWidgets('QuoteChange can show just the amount or just the percent', (tester) async {
    final stock = StockUniverse.bySymbol('RELIANCE'); // previous close 1,485.40
    final quote = Quote.opening(stock, open: stock.previousClose, at: DateTime(2026, 12)).applyTick(
      PriceTick(symbol: 'RELIANCE', price: Money.parse('1505.90'), timestamp: DateTime(2026, 12)),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Column(
            children: [
              QuoteChange(quote: quote, format: QuoteChangeFormat.amount),
              QuoteChange(quote: quote, format: QuoteChangeFormat.percent, colored: false),
            ],
          ),
        ),
      ),
    );

    expect(find.text('+20.50'), findsOneWidget);
    expect(find.text('+1.38%'), findsOneWidget);
    expect(MoneyFormat.percent(quote.changePercent), '+1.38%');
  });
}
