import 'dart:async';

import 'package:dartz/dartz.dart' show Either, Left, Right, Unit, unit;
import 'package:flutter/foundation.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/error/generic_failure.dart';
import 'package:trading_app/core/error/storage_failure.dart';
import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/features/trading/data/datasource/portfolio_local_datasource.dart';
import 'package:trading_app/features/trading/data/models/portfolio_model.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/domain/repositories/portfolio_repository.dart';

/// Keeps the portfolio in memory and saves every change before publishing
/// it: unlike watchlists, a trade must never appear that wasn't stored.
class PortfolioRepositoryImpl implements PortfolioRepository {
  /// Loads the saved portfolio, or starts with the initial wallet on first
  /// launch (or when the save is unreadable).
  PortfolioRepositoryImpl({required PortfolioLocalDataSource localDataSource})
      : _localDataSource = localDataSource,
        _portfolio = localDataSource.load()?.toEntity() ?? Portfolio.initial();

  final PortfolioLocalDataSource _localDataSource;
  final StreamController<Portfolio> _changes = StreamController<Portfolio>.broadcast(sync: true);
  Portfolio _portfolio;

  @override
  Portfolio get portfolio => _portfolio;

  @override
  Stream<Portfolio> watchPortfolio() => _changes.stream;

  @override
  Future<Either<Failure, Unit>> save(Portfolio portfolio) async {
    try {
      await _localDataSource.save(PortfolioModel.fromEntity(portfolio));
    } on StorageException catch (error) {
      debugPrint('Portfolio not saved: $error');
      return const Left(StorageFailure());
    } on Object catch (error) {
      debugPrint('Unexpected error saving the portfolio: $error');
      return const Left(GenericFailure());
    }
    _portfolio = portfolio;
    if (!_changes.isClosed) {
      _changes.add(portfolio);
    }
    return const Right(unit);
  }

  Future<void> dispose() => _changes.close();
}
