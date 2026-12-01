import 'package:dartz/dartz.dart' show Either, Right;

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/domain/repositories/portfolio_repository.dart';

/// The wallet, holdings and order history as they are now.
class GetPortfolio implements SyncUseCase<Portfolio, NoParams> {
  const GetPortfolio({required this.portfolioRepository});

  final PortfolioRepository portfolioRepository;

  @override
  Either<Failure, Portfolio> call(NoParams params) => Right(portfolioRepository.portfolio);
}
