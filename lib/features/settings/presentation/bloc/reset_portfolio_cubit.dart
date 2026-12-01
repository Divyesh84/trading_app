import 'package:equatable/equatable.dart';

import 'package:trading_app/core/bloc/safe_cubit.dart';
import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/usecase/usecase.dart';
import 'package:trading_app/features/trading/domain/usecases/reset_portfolio.dart';

part 'reset_portfolio_state.dart';

/// "Reset account" in the settings sheet: puts the wallet back to the
/// starting balance and clears holdings and orders. The sheet asks for
/// confirmation first, then reports the outcome from [state].
class ResetPortfolioCubit extends SafeCubit<ResetPortfolioState> {
  ResetPortfolioCubit({required ResetPortfolio resetPortfolio})
      : _resetPortfolio = resetPortfolio,
        super(const ResetPortfolioIdle());

  final ResetPortfolio _resetPortfolio;

  Future<void> reset() async {
    if (state is ResetPortfolioInProgress) {
      return;
    }
    emit(const ResetPortfolioInProgress());
    final result = await _resetPortfolio(const NoParams());
    emit(result.fold<ResetPortfolioState>(ResetPortfolioFailed.new, (_) => const ResetPortfolioDone()));
  }
}
