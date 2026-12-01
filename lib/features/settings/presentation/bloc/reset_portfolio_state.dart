part of 'reset_portfolio_cubit.dart';

sealed class ResetPortfolioState extends Equatable {
  const ResetPortfolioState();

  @override
  List<Object> get props => const [];
}

final class ResetPortfolioIdle extends ResetPortfolioState {
  const ResetPortfolioIdle();
}

final class ResetPortfolioInProgress extends ResetPortfolioState {
  const ResetPortfolioInProgress();
}

final class ResetPortfolioDone extends ResetPortfolioState {
  const ResetPortfolioDone();
}

/// Nothing was changed; [failure] says why.
final class ResetPortfolioFailed extends ResetPortfolioState {
  const ResetPortfolioFailed(this.failure);

  final Failure failure;

  @override
  List<Object> get props => [failure];
}
