part of 'order_ticket_bloc.dart';

sealed class OrderTicketEvent {
  const OrderTicketEvent();
}

/// Starts following the stock's price, the portfolio and the feed. Added
/// once, when the bloc is created.
final class WatchOrderTicketEvent extends OrderTicketEvent {
  const WatchOrderTicketEvent();
}

/// A stock was picked in the stock selector.
final class SelectStockEvent extends OrderTicketEvent {
  const SelectStockEvent(this.symbol);

  final String symbol;
}

/// BUY or SELL was picked.
final class SelectOrderSideEvent extends OrderTicketEvent {
  const SelectOrderSideEvent(this.side);

  final OrderSide side;
}

/// The text in the quantity box changed (typed, or stepped with ±).
final class ChangeQuantityEvent extends OrderTicketEvent {
  const ChangeQuantityEvent(this.text);

  final String text;
}

/// Submit was tapped.
final class PlaceMarketOrderEvent extends OrderTicketEvent {
  const PlaceMarketOrderEvent();
}
