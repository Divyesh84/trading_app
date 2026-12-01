import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/injector/injector_instance.dart';
import 'package:trading_app/core/shared/widgets/inline_message.dart';
import 'package:trading_app/core/theme/market_colors.dart';
import 'package:trading_app/core/theme/numeric_text.dart';
import 'package:trading_app/core/utils/money_format.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/market/presentation/widgets/feed_status_button.dart';
import 'package:trading_app/features/market/presentation/widgets/flashing_price.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_change.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_row.dart';
import 'package:trading_app/features/market/presentation/widgets/stock_selector_sheet.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/presentation/bloc/order_ticket_bloc.dart';
import 'package:trading_app/features/trading/presentation/pages/order_confirmation_page.dart';
import 'package:trading_app/features/trading/presentation/ui_models/quantity_input.dart';

// Keys for finding these widgets in tests.
const ValueKey<String> availableBalanceKey = ValueKey('available-balance');
const ValueKey<String> heldQuantityKey = ValueKey('held-quantity');
const ValueKey<String> orderErrorKey = ValueKey('order-error');
const ValueKey<String> orderValueKey = ValueKey('order-value');
const ValueKey<String> quantityFieldKey = ValueKey('quantity-field');
const ValueKey<String> sideSelectorKey = ValueKey('side-selector');
const ValueKey<String> stockFieldKey = ValueKey('stock-field');
const ValueKey<String> submitErrorKey = ValueKey('submit-error');
const ValueKey<String> submitOrderKey = ValueKey('submit-order');
const ValueKey<String> ticketLtpKey = ValueKey('ticket-ltp');

/// Buy/Sell ticket for a simulated market order on one instrument.
///
/// Opened from a watchlist, holdings, market or order row, the stock is
/// pre-filled (and can still be changed); opened from the Trade button it
/// starts blank and the stock is chosen in the form.
///
/// The LTP, projected order value and every balance/holding check update
/// live as prices tick ([OrderTicketBloc]). Validation is shown inline, and
/// submit is only enabled when the order would be accepted at the current
/// price. The order itself fills at the LTP at the moment it is processed.
class OrderTicketPage extends StatelessWidget {
  const OrderTicketPage({
    super.key,
    this.symbol,
    this.initialSide = OrderSide.buy,
  });

  /// The pre-filled stock, or null for a blank ticket.
  final String? symbol;
  final OrderSide initialSide;

  static const String path = '/ticket';

  /// `/ticket`, `/ticket?symbol=TCS` or `/ticket?symbol=TCS&side=sell`.
  static String route({String? symbol, OrderSide side = OrderSide.buy}) {
    final query = {'symbol': ?symbol, if (side != OrderSide.buy) 'side': side.name};
    // An empty map would still add a bare '?'.
    return Uri(path: path, queryParameters: query.isEmpty ? null : query).toString();
  }

  /// Opens the ticket over the current page; Done on the confirmation
  /// comes back here.
  static Future<void> open(
    BuildContext context,
    String? symbol, {
    OrderSide side = OrderSide.buy,
  }) =>
      context.push<void>(route(symbol: symbol, side: side));

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<OrderTicketBloc>(param1: OrderTicketParam(symbol: symbol, side: initialSide))
        ..add(const WatchOrderTicketEvent()),
      child: const _OrderTicketView(),
    );
  }
}

class _OrderTicketView extends StatefulWidget {
  const _OrderTicketView();

  @override
  State<_OrderTicketView> createState() => _OrderTicketViewState();
}

class _OrderTicketViewState extends State<_OrderTicketView> {
  final TextEditingController _quantity = TextEditingController(text: '${OrderTicketState.defaultQuantity}');

  OrderTicketBloc get _bloc => context.read<OrderTicketBloc>();

  @override
  void initState() {
    super.initState();
    _quantity.addListener(_onQuantityChanged);
  }

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  void _onQuantityChanged() => _bloc.add(ChangeQuantityEvent(_quantity.text));

  /// The ± buttons: step from the number in the box (from zero if it isn't
  /// one), staying between 1 and the order limit.
  void _step(int delta) {
    final current = switch (QuantityInput.parse(_quantity.text)) {
      ValidQuantity(:final value) => value,
      InvalidQuantityInput() => 0,
    };
    final text = '${math.max(1, math.min(OrderLimits.maxQuantity, current + delta))}';
    _quantity.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Future<void> _pickStock(String? current) async {
    final bloc = _bloc;
    final picked = await showStockSelector(context, selected: current);
    if (picked != null) {
      bloc.add(SelectStockEvent(picked));
    }
  }

  /// The confirmation replaces the ticket, so Done goes back to where the
  /// ticket was opened.
  void _openConfirmation(BuildContext context, OrderTicketState state) {
    if (state.submission case SubmissionSucceeded(:final order)) {
      context.pushReplacement(OrderConfirmationPage.route(order.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocConsumer<OrderTicketBloc, OrderTicketState>(
      listenWhen: (previous, current) => previous.submission != current.submission,
      listener: _openConfirmation,
      // The form. The live figures (price, summary, submit bar) rebuild on
      // their own as prices tick.
      buildWhen: (previous, current) =>
          previous.symbol != current.symbol ||
          previous.side != current.side ||
          previous.quantity != current.quantity ||
          previous.submission != current.submission,
      builder: (context, state) {
        final symbol = state.symbol;
        final quantity = state.quantity;
        final sideColor = _sideColor(context, state.side);
        final onSide = _onColor(sideColor);
        final sideWord = state.side == OrderSide.buy ? 'Buy' : 'Sell';
        final submitFailure = switch (state.submission) {
          SubmissionFailed(:final failure) => failure,
          _ => null,
        };

        return Scaffold(
          // A plain white page; the tinted header colour is for the main tabs.
          backgroundColor: theme.colorScheme.surface,
          appBar: AppBar(
            backgroundColor: sideColor,
            foregroundColor: onSide,
            titleTextStyle: theme.textTheme.titleLarge?.copyWith(color: onSide, fontWeight: FontWeight.w600),
            title: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(symbol == null ? 'New order' : '$sideWord $symbol'),
                Text(
                  symbol == null ? 'Choose a stock to trade' : 'NSE · Market order',
                  style: theme.textTheme.bodySmall?.copyWith(color: onSide.withValues(alpha: 0.8)),
                ),
              ],
            ),
            actions: const [FeedStatusButton(), SizedBox(width: 4)],
          ),
          body: Column(
            children: [
              _TicketHeader(
                color: sideColor,
                onColor: onSide,
                side: state.side,
                onSideChanged: state.isBusy ? null : (side) => _bloc.add(SelectOrderSideEvent(side)),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  children: [
                    _StockField(
                      symbol: symbol,
                      enabled: !state.isBusy,
                      onTap: () => _pickStock(symbol),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: _QuantityField(
                            controller: _quantity,
                            enabled: !state.isBusy,
                            errorText: quantity is InvalidQuantityInput ? quantity.message : null,
                            onStep: _step,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(flex: 2, child: _MarketPriceField()),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _InfoChip(label: 'Market', selected: true),
                        _InfoChip(label: 'Delivery (CNC)', selected: true),
                        _InfoChip(label: 'NSE', selected: false),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Market order: fills at the last traded price when you submit.',
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 20),
                    if (symbol == null)
                      const InlineMessage.info(
                        'Choose a stock to see the order value and your available balance or holdings for it.',
                      )
                    else
                      const _OrderSummary(),
                    if (submitFailure != null) ...[
                      const SizedBox(height: 12),
                      InlineMessage.error(submitFailure.message, key: submitErrorKey),
                    ],
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant, width: 0.6)),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: _SubmitBar(color: sideColor, onColor: onSide),
              ),
            ),
          ),
        );
      },
    );
  }
}

Color _sideColor(BuildContext context, OrderSide side) {
  final colors = MarketColors.of(context);
  return side == OrderSide.buy ? colors.buy : colors.sell;
}

Color _onColor(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.dark ? Colors.white : Colors.black;

/// The coloured band under the app bar: live LTP and change, plus the
/// Buy/Sell switch, like a broker's order window header.
class _TicketHeader extends StatelessWidget {
  const _TicketHeader({
    required this.color,
    required this.onColor,
    required this.side,
    required this.onSideChanged,
  });

  final Color color;
  final Color onColor;
  final OrderSide side;
  final ValueChanged<OrderSide>? onSideChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtle = onColor.withValues(alpha: 0.85);
    return ColoredBox(
      color: color,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: BlocSelector<OrderTicketBloc, OrderTicketState, Quote?>(
                selector: (state) => state.quote,
                builder: (context, quote) => quote == null
                    ? Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '—',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: onColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Live price appears once you choose a stock',
                              style: theme.textTheme.bodySmall?.copyWith(color: subtle),
                            ),
                          ],
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FlashingPrice(
                            key: ticketLtpKey,
                            quote: quote,
                            showCurrencySymbol: true,
                            flash: false,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: onColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: QuoteChange(
                              quote: quote,
                              colored: false,
                              style: theme.textTheme.bodySmall?.copyWith(color: subtle),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            _SideSwitch(side: side, color: color, onColor: onColor, onChanged: onSideChanged),
          ],
        ),
      ),
    );
  }
}

/// BUY | SELL pill on the coloured header.
class _SideSwitch extends StatelessWidget {
  const _SideSwitch({
    required this.side,
    required this.color,
    required this.onColor,
    required this.onChanged,
  });

  final OrderSide side;
  final Color color;
  final Color onColor;
  final ValueChanged<OrderSide>? onChanged;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700);
    return Container(
      key: sideSelectorKey,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: onColor.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final option in OrderSide.values)
            GestureDetector(
              onTap: onChanged == null || option == side ? null : () => onChanged!(option),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: option == side ? onColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Text(
                  option.label,
                  style: style?.copyWith(color: option == side ? color : onColor),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The stock being traded. Tapping opens the stock picker; shows a
/// placeholder on a blank ticket.
class _StockField extends StatelessWidget {
  const _StockField({required this.symbol, required this.enabled, required this.onTap});

  final String? symbol;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final code = symbol;
    final stock = code == null ? null : StockUniverse.bySymbol(code);
    return InkWell(
      key: stockFieldKey,
      borderRadius: BorderRadius.circular(8),
      onTap: enabled ? onTap : null,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Stock',
          floatingLabelBehavior: FloatingLabelBehavior.always,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          suffixIcon: Icon(Icons.expand_more, color: muted),
        ),
        child: stock == null
            ? Text(
                'Select a stock',
                style: theme.textTheme.titleMedium?.copyWith(color: muted),
              )
            : Row(
                children: [
                  Text(
                    stock.symbol,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 8),
                  const ExchangeTag(),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      stock.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _QuantityField extends StatelessWidget {
  const _QuantityField({
    required this.controller,
    required this.enabled,
    required this.errorText,
    required this.onStep,
  });

  final TextEditingController controller;
  final bool enabled;
  final String? errorText;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: quantityFieldKey,
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      inputFormatters: [LengthLimitingTextInputFormatter(12)],
      style: Theme.of(context).textTheme.titleMedium.tabular.copyWith(fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: 'Qty.',
        errorText: errorText,
        errorMaxLines: 3,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        prefixIcon: IconButton(
          tooltip: 'Decrease quantity',
          onPressed: enabled ? () => onStep(-1) : null,
          icon: const Icon(Icons.remove, size: 20),
        ),
        suffixIcon: IconButton(
          tooltip: 'Increase quantity',
          onPressed: enabled ? () => onStep(1) : null,
          icon: const Icon(Icons.add, size: 20),
        ),
      ),
    );
  }
}

/// Read-only price box: this simulator only places market orders.
class _MarketPriceField extends StatelessWidget {
  const _MarketPriceField();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InputDecorator(
      decoration: InputDecoration(
        labelText: 'Price',
        enabled: false,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Text(
        'Market',
        textAlign: TextAlign.center,
        style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label, required this.selected});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: selected ? scheme.primary.withValues(alpha: 0.10) : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
        ),
      ),
    );
  }
}

/// Required amount (or proceeds), available balance and the submit button.
/// Rebuilds as prices tick.
class _SubmitBar extends StatelessWidget {
  const _SubmitBar({required this.color, required this.onColor});

  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall.tabular.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return BlocBuilder<OrderTicketBloc, OrderTicketState>(
      builder: (context, state) {
        final symbol = state.symbol;
        final quantity = state.quantity;
        final orderValue = state.check.orderValue;
        final shownValue = orderValue == null ? '—' : MoneyFormat.format(orderValue);
        final sideWord = state.side == OrderSide.buy ? 'BUY' : 'SELL';
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    state.side == OrderSide.buy ? 'Required $shownValue' : 'Proceeds $shownValue',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: muted,
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    'Available ${MoneyFormat.format(state.portfolio.cash)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FilledButton(
              key: submitOrderKey,
              style: FilledButton.styleFrom(
                backgroundColor: color,
                foregroundColor: onColor,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: state.canSubmit
                  ? () => context.read<OrderTicketBloc>().add(const PlaceMarketOrderEvent())
                  : null,
              child: state.isBusy
                  ? SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: onColor),
                    )
                  : Text(
                      symbol == null
                          ? 'CHOOSE A STOCK'
                          : quantity is ValidQuantity
                              ? '$sideWord ${MoneyFormat.quantity(quantity.value)} × $symbol'
                              : sideWord,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ).tabular,
                    ),
            ),
          ],
        );
      },
    );
  }
}

/// LTP, order value, balance or holding, and why the order is blocked (if
/// it is). Rebuilds as prices tick.
class _OrderSummary extends StatelessWidget {
  const _OrderSummary();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OrderTicketBloc, OrderTicketState>(
      builder: (context, state) {
        final quote = state.quote;
        if (quote == null) {
          return const SizedBox.shrink();
        }
        final side = state.side;
        final portfolio = state.portfolio;
        final orderValue = state.check.orderValue;
        final rejection = state.check.failure;
        final holding = portfolio.holdings[quote.symbol];
        final quantity = state.quantity;
        final rows = <Widget>[
          _SummaryRow(label: 'LTP', value: MoneyFormat.format(quote.ltp)),
          _SummaryRow(
            key: orderValueKey,
            label: 'Order value (qty × LTP)',
            value: orderValue == null ? '—' : MoneyFormat.format(orderValue),
            emphasize: true,
          ),
          if (side == OrderSide.buy) ...[
            _SummaryRow(
              key: availableBalanceKey,
              label: 'Available balance',
              value: MoneyFormat.format(portfolio.cash),
            ),
            if (orderValue != null && rejection == null)
              _SummaryRow(
                label: 'Balance after order',
                value: MoneyFormat.format(portfolio.cash - orderValue),
              ),
            if (holding != null)
              _SummaryRow(
                label: 'Already held',
                value: '${MoneyFormat.quantity(holding.quantity)} @ ${MoneyFormat.format(holding.averageCost)}',
              ),
          ] else ...[
            _SummaryRow(
              key: heldQuantityKey,
              label: 'Shares held',
              value: holding == null
                  ? '0'
                  : '${MoneyFormat.quantity(holding.quantity)} @ ${MoneyFormat.format(holding.averageCost)}',
            ),
            if (holding != null && orderValue != null && quantity is ValidQuantity && rejection == null)
              _SummaryRow(
                label: 'Est. realised P&L',
                value: MoneyFormat.format(
                  orderValue - holding.invested.scaled(quantity.value, holding.quantity),
                  signed: true,
                ),
              ),
          ],
        ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Column(children: rows),
              ),
            ),
            if (rejection != null) ...[
              const SizedBox(height: 12),
              InlineMessage.error(rejection.message, key: orderErrorKey),
            ],
          ],
        );
      },
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.emphasize = false,
    super.key,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final valueStyle = (emphasize ? theme.textTheme.titleSmall : theme.textTheme.bodyMedium)
        .tabular
        .copyWith(fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          Text(value, style: valueStyle),
        ],
      ),
    );
  }
}
