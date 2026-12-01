import 'package:dartz/dartz.dart' show Left, Right;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/market/domain/failures/market_failure.dart';
import 'package:trading_app/features/market/domain/usecases/get_latest_quote.dart';

import '../../../../support/mocks.dart';

void main() {
  final repository = MockMarketRepository();
  final getLatestQuote = GetLatestQuote(marketRepository: repository);

  test('returns the newest quote', () {
    final quote = Quote.opening(StockUniverse.bySymbol('TCS'), open: StockUniverse.bySymbol('TCS').previousClose, at: DateTime(2026));
    when(() => repository.latestQuote('TCS')).thenReturn(Right(quote));

    expect(getLatestQuote(const GetLatestQuoteParam('TCS')), Right<Failure, Quote>(quote));
  });

  test('passes on the failure for an unknown symbol', () {
    when(() => repository.latestQuote('NOPE')).thenReturn(const Left(UnknownStockFailure('NOPE')));

    expect(getLatestQuote(const GetLatestQuoteParam('NOPE')), const Left<Failure, Quote>(UnknownStockFailure('NOPE')));
  });

  test('params compare by symbol', () {
    expect(const GetLatestQuoteParam('TCS'), const GetLatestQuoteParam('TCS'));
  });
}
