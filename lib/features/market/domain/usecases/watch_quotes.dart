import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/entities/market_snapshot.dart';
import 'package:trading_app/features/market/domain/repositories/market_repository.dart';

/// Live prices: a new [MarketSnapshot] whenever any price changes, at most
/// once per frame.
class WatchQuotes implements StreamUseCase<MarketSnapshot, NoParams> {
  const WatchQuotes({required this.marketRepository});

  final MarketRepository marketRepository;

  @override
  Stream<MarketSnapshot> call(NoParams params) => marketRepository.watchQuotes();
}
