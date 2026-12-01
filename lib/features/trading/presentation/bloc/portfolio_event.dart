part of 'portfolio_bloc.dart';

sealed class PortfolioEvent {
  const PortfolioEvent();
}

/// Starts following the portfolio. Added once, when the bloc is created.
final class WatchPortfolioEvent extends PortfolioEvent {
  const WatchPortfolioEvent();
}
