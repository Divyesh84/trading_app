part of 'order_ticket_bloc.dart';

/// The ticket's form, the live values it is checked against, and where the
/// order is in being placed.
final class OrderTicketState extends Equatable {
  const OrderTicketState({
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.quote,
    required this.portfolio,
    this.check = TicketCheck.none,
    this.submission = const SubmissionIdle(),
  });

  /// The quantity a new ticket starts with.
  static const int defaultQuantity = 1;

  /// Null until a stock is chosen (a ticket opened from the Trade button).
  final String? symbol;
  final OrderSide side;
  final QuantityInput quantity;

  /// The stock's quote as shown on every other screen; null until a stock
  /// is chosen.
  final Quote? quote;

  /// For the available balance and the shares already held.
  final Portfolio portfolio;

  /// The order checked against [quote], [portfolio] and the feed.
  final TicketCheck check;

  final OrderSubmission submission;

  /// From submit until the ticket closes: the form is locked and the
  /// button shows progress.
  bool get isBusy => submission is SubmissionInProgress || submission is SubmissionSucceeded;

  bool get canSubmit => !isBusy && check.canSubmit;

  OrderTicketState copyWith({
    String? symbol,
    OrderSide? side,
    QuantityInput? quantity,
    Quote? quote,
    Portfolio? portfolio,
    TicketCheck? check,
    OrderSubmission? submission,
  }) =>
      OrderTicketState(
        symbol: symbol ?? this.symbol,
        side: side ?? this.side,
        quantity: quantity ?? this.quantity,
        quote: quote ?? this.quote,
        portfolio: portfolio ?? this.portfolio,
        check: check ?? this.check,
        submission: submission ?? this.submission,
      );

  @override
  List<Object?> get props => [symbol, side, quantity, quote, portfolio, check, submission];
}

/// Where the order is in being placed.
sealed class OrderSubmission extends Equatable {
  const OrderSubmission();

  @override
  List<Object> get props => const [];
}

/// Not submitted yet (or edited since a failed attempt).
final class SubmissionIdle extends OrderSubmission {
  const SubmissionIdle();
}

final class SubmissionInProgress extends OrderSubmission {
  const SubmissionInProgress();
}

/// The order was not placed; [failure] says why.
final class SubmissionFailed extends OrderSubmission {
  const SubmissionFailed(this.failure);

  final Failure failure;

  @override
  List<Object> get props => [failure];
}

/// The order filled; the ticket opens the confirmation.
final class SubmissionSucceeded extends OrderSubmission {
  const SubmissionSucceeded(this.order);

  final Order order;

  @override
  List<Object> get props => [order];
}
