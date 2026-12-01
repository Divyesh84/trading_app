import 'package:dartz/dartz.dart' show Either, Unit;
import 'package:equatable/equatable.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/market/domain/repositories/market_repository.dart';

/// Changes how often the simulated feed ticks. Fails with
/// `FixedTickRateFailure` for a feed whose rate can't change.
class SetTickRate implements SyncUseCase<Unit, SetTickRateParam> {
  const SetTickRate({required this.marketRepository});

  final MarketRepository marketRepository;

  @override
  Either<Failure, Unit> call(SetTickRateParam params) =>
      marketRepository.setTickRate(params.ticksPerSecondPerStock);
}

class SetTickRateParam extends Equatable {
  const SetTickRateParam(this.ticksPerSecondPerStock);

  final double ticksPerSecondPerStock;

  @override
  List<Object> get props => [ticksPerSecondPerStock];
}
