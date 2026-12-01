import 'package:trading_app/core/bloc/safe_cubit.dart';
import 'package:trading_app/features/holdings/domain/entities/holdings_sort.dart';

/// How the Holdings tab orders its rows. Starts with the biggest P&L first.
class HoldingsSortCubit extends SafeCubit<HoldingsSort> {
  HoldingsSortCubit() : super(HoldingsSort.initial);

  /// Sorts by [field] in that field's natural direction.
  void sortBy(HoldingsSortField field) => emit(HoldingsSort.byField(field));

  void reverse() => emit(state.reversed());
}
