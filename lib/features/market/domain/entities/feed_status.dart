import 'package:equatable/equatable.dart';

/// Whether prices are flowing, and how fast the simulated feed ticks.
class FeedStatus extends Equatable {
  const FeedStatus({
    required this.isRunning,
    required this.stockCount,
    this.ticksPerSecondPerStock,
  });

  /// Orders are refused while this is false.
  final bool isRunning;

  final int stockCount;

  /// The simulated tick rate, or null when the feed's rate is fixed (a real
  /// exchange connection, or a test feed).
  final double? ticksPerSecondPerStock;

  bool get isRateAdjustable => ticksPerSecondPerStock != null;

  /// Ticks per second across all stocks, or null when the rate is fixed.
  double? get ticksPerSecond {
    final perStock = ticksPerSecondPerStock;
    return perStock == null ? null : perStock * stockCount;
  }

  @override
  List<Object?> get props => [isRunning, stockCount, ticksPerSecondPerStock];
}
