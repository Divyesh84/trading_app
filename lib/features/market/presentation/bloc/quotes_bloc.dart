import 'package:bloc/bloc.dart';

import 'package:trading_app/core/bloc/safe_bloc.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/usecases/get_market_snapshot.dart';
import 'package:trading_app/features/market/domain/usecases/watch_quotes.dart';

part 'quotes_event.dart';

/// Live prices for the whole app. The state is the [MarketSnapshot] on
/// screen; it is replaced at most once per frame.
///
/// Prices exist from the first frame (every stock opens at a price), so
/// unlike a loading-style bloc there is no initial or error state.
///
/// Widgets don't watch the whole snapshot: a price cell uses
/// `QuoteBuilder`, which selects its one stock, so a tick on RELIANCE never
/// rebuilds anything that shows TCS.
class QuotesBloc extends SafeBloc<QuotesEvent, MarketSnapshot> {
  QuotesBloc({
    required GetMarketSnapshot getMarketSnapshot,
    required WatchQuotes watchQuotes,
  })  : _getMarketSnapshot = getMarketSnapshot,
        _watchQuotes = watchQuotes,
        super(getMarketSnapshot(const NoParams()).getOrElse(() => MarketSnapshot.empty)) {
    on<WatchQuotesEvent>(_onWatchQuotes);
  }

  final GetMarketSnapshot _getMarketSnapshot;
  final WatchQuotes _watchQuotes;

  Future<void> _onWatchQuotes(WatchQuotesEvent event, Emitter<MarketSnapshot> emit) {
    // Catch up with any prices published between construction and now,
    // then follow every new snapshot.
    emit(_getMarketSnapshot(const NoParams()).getOrElse(() => state));
    return emit.forEach(_watchQuotes(const NoParams()), onData: (snapshot) => snapshot);
  }
}
