import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/domain/repositories/portfolio_repository.dart';

/// Every change to the portfolio: an order filled, or the account reset.
class WatchPortfolio implements StreamUseCase<Portfolio, NoParams> {
  const WatchPortfolio({required this.portfolioRepository});

  final PortfolioRepository portfolioRepository;

  @override
  Stream<Portfolio> call(NoParams params) => portfolioRepository.watchPortfolio();
}
