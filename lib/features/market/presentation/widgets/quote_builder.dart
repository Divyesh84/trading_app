import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/presentation/bloc/quotes_bloc.dart';

/// Builds a widget from one stock's live quote, and rebuilds it only when
/// *that* quote changes: a tick on any other stock never reaches it.
///
/// Every price cell in the app is built through this, which is what keeps
/// 50+ ticks per second cheap.
class QuoteBuilder extends StatelessWidget {
  const QuoteBuilder({required this.symbol, required this.builder, super.key});

  final String symbol;
  final Widget Function(BuildContext context, Quote quote) builder;

  @override
  Widget build(BuildContext context) => BlocSelector<QuotesBloc, MarketSnapshot, Quote>(
        selector: (snapshot) => snapshot.quoteOf(symbol),
        builder: builder,
      );
}
