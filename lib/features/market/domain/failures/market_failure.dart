import 'package:trading_app/core/error/failure.dart';

/// A price was asked for a symbol the market doesn't list.
class UnknownStockFailure extends Failure {
  const UnknownStockFailure(this.symbol);

  final String symbol;

  @override
  String get message => '$symbol is not a tradable instrument.';

  @override
  List<Object> get props => [symbol];
}

/// The feed's tick rate can't be changed (only the simulated feed's can).
class FixedTickRateFailure extends Failure {
  const FixedTickRateFailure();

  @override
  String get message => "This market feed's tick rate can't be changed.";
}
