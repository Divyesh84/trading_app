import 'package:dartz/dartz.dart' show Either, Unit;

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';

/// The wallet, holdings and order history, kept in memory and saved to the
/// device.
abstract interface class PortfolioRepository {
  /// The current portfolio. Loaded once at start-up; the starting wallet if
  /// nothing was saved yet.
  Portfolio get portfolio;

  /// Each new value of [portfolio].
  Stream<Portfolio> watchPortfolio();

  /// Saves [portfolio] and only then makes it current, so a trade is never
  /// shown that wasn't stored. Fails with a `StorageFailure` when it can't
  /// be written, leaving the current portfolio unchanged.
  Future<Either<Failure, Unit>> save(Portfolio portfolio);
}
