import 'package:dartz/dartz.dart' show Either, Unit;

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/domain/repositories/portfolio_repository.dart';

/// Restores the starting wallet and clears holdings and order history.
/// Fails, changing nothing, when the reset can't be saved.
class ResetPortfolio implements UseCase<Unit, NoParams> {
  const ResetPortfolio({required this.portfolioRepository});

  final PortfolioRepository portfolioRepository;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) => portfolioRepository.save(Portfolio.initial());
}
