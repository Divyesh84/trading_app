import 'package:dartz/dartz.dart' show Either;
import 'package:equatable/equatable.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/repositories/market_repository.dart';

/// The newest quote for a stock, including ticks not yet painted. Market
/// orders fill at this price, never at a frame-old one.
class GetLatestQuote implements SyncUseCase<Quote, GetLatestQuoteParam> {
  const GetLatestQuote({required this.marketRepository});

  final MarketRepository marketRepository;

  @override
  Either<Failure, Quote> call(GetLatestQuoteParam params) =>
      marketRepository.latestQuote(params.symbol);
}

class GetLatestQuoteParam extends Equatable {
  const GetLatestQuoteParam(this.symbol);

  final String symbol;

  @override
  List<Object> get props => [symbol];
}
