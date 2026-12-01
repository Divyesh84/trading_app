import 'package:material_ui/material_ui.dart';

import 'package:trading_app/features/trading/presentation/order_ticket_screen.dart';

/// The floating "Trade" button shown on every tab. Opens a blank Buy/Sell
/// ticket where the stock is chosen in the form (rows open it pre-filled).
class TradeFab extends StatelessWidget {
  const TradeFab({super.key});

  /// Bottom padding for scrolling lists so the button never hides the last
  /// row.
  static const double clearance = 88;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FloatingActionButton.extended(
      key: const Key('trade-fab'),
      heroTag: null,
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      onPressed: () => OrderTicketScreen.open(context, null),
      icon: const Icon(Icons.swap_vert),
      label: const Text('Trade'),
    );
  }
}
