import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/features/home/presentation/home_tab.dart';
import 'package:trading_app/features/home/presentation/pages/home_page.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/presentation/pages/order_confirmation_page.dart';
import 'package:trading_app/features/trading/presentation/pages/order_ticket_page.dart';

/// `/` opens the first tab.
final rootRoute = GoRoute(
  path: '/',
  redirect: (_, _) => HomeTab.watchlist.route,
);

/// The four tabs. Every tab gives the page the same key, so switching tabs
/// updates the page in place: no transition, and scroll positions survive.
/// An unknown tab opens the first one.
final homePageRoute = GoRoute(
  path: HomePage.path,
  redirect: (_, state) =>
      HomeTab.fromName(state.pathParameters['tab']) == null ? HomeTab.watchlist.route : null,
  pageBuilder: (_, state) => MaterialPage<void>(
    key: HomePage.pageKey,
    child: HomePage(tab: HomeTab.fromName(state.pathParameters['tab'])!),
  ),
);

/// `/ticket?symbol=TCS&side=sell`. Both are optional: without a (known)
/// stock the ticket opens blank, and the side defaults to buy.
final orderTicketPageRoute = GoRoute(
  path: OrderTicketPage.path,
  builder: (_, state) {
    final symbol = state.uri.queryParameters['symbol'];
    return OrderTicketPage(
      symbol: symbol != null && StockUniverse.isKnown(symbol) ? symbol : null,
      initialSide: OrderSide.values.asNameMap()[state.uri.queryParameters['side']] ?? OrderSide.buy,
    );
  },
);

/// `/order/<id>`: an executed order, opened from the ticket.
final orderConfirmationPageRoute = GoRoute(
  path: OrderConfirmationPage.path,
  builder: (_, state) => OrderConfirmationPage(orderId: state.pathParameters['orderId']!),
);
