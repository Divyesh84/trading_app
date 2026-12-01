import 'package:bloc/bloc.dart';

import 'package:trading_app/core/bloc/safe_bloc.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/domain/usecases/get_portfolio.dart';
import 'package:trading_app/features/trading/domain/usecases/watch_portfolio.dart';

part 'portfolio_event.dart';

/// The wallet, holdings and order history for the whole app (Holdings and
/// Orders tabs, the order confirmation). The state is the [Portfolio]; it
/// changes when an order fills or the account is reset, never on a price
/// tick (live values are worked out from prices where they are shown).
///
/// The portfolio is loaded from the device at start-up, so there is no
/// loading or error state.
class PortfolioBloc extends SafeBloc<PortfolioEvent, Portfolio> {
  PortfolioBloc({
    required GetPortfolio getPortfolio,
    required WatchPortfolio watchPortfolio,
  })  : _getPortfolio = getPortfolio,
        _watchPortfolio = watchPortfolio,
        super(getPortfolio(const NoParams()).getOrElse(Portfolio.initial)) {
    on<WatchPortfolioEvent>(_onWatchPortfolio);
  }

  final GetPortfolio _getPortfolio;
  final WatchPortfolio _watchPortfolio;

  Future<void> _onWatchPortfolio(WatchPortfolioEvent event, Emitter<Portfolio> emit) {
    // Catch up with any change made between construction and now, then
    // follow every new value.
    emit(_getPortfolio(const NoParams()).getOrElse(() => state));
    return emit.forEach(_watchPortfolio(const NoParams()), onData: (portfolio) => portfolio);
  }
}
