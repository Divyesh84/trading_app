import 'package:material_ui/material_ui.dart';

import 'package:trading_app/features/trading/presentation/pages/order_ticket_page.dart';

// Keys for finding these widgets in tests.
const ValueKey<String> tradeFabKey = ValueKey('trade-fab');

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
      key: tradeFabKey,
      heroTag: null,
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      onPressed: () => OrderTicketPage.open(context, null),
      icon: const Icon(Icons.swap_vert),
      label: const Text('Trade'),
    );
  }
}
