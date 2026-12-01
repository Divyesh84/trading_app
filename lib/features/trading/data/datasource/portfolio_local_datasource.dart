import 'package:trading_app/features/trading/data/models/portfolio_model.dart';

/// Reads and writes the saved portfolio on the device.
abstract interface class PortfolioLocalDataSource {
  /// The saved portfolio, or null if there is none (first launch) or the
  /// save is unreadable.
  PortfolioModel? load();

  /// Throws a `StorageException` if the portfolio couldn't be written.
  Future<void> save(PortfolioModel portfolio);
}
