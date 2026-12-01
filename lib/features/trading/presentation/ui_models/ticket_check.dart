import 'package:equatable/equatable.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/shared/entities/money.dart';

/// The order ticket's live verdict on the order as it stands: what it is
/// worth at the price on screen, and why it would be rejected, if it would.
class TicketCheck extends Equatable {
  const TicketCheck({this.orderValue, this.failure});

  /// No stock chosen yet, or the quantity isn't a number of shares (the
  /// quantity box explains why).
  static const TicketCheck none = TicketCheck();

  /// Quantity × LTP on screen.
  final Money? orderValue;

  /// Why the order would be rejected right now.
  final Failure? failure;

  bool get canSubmit => orderValue != null && failure == null;

  @override
  List<Object?> get props => [orderValue, failure];
}
