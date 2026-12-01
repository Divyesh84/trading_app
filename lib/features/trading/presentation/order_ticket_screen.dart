import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/money_format.dart';
import 'package:trading_app/core/theme/market_colors.dart';
import 'package:trading_app/core/theme/numeric_text.dart';
import 'package:trading_app/core/widgets/inline_message.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/market/domain/stock.dart';
import 'package:trading_app/features/market/presentation/widgets/feed_status_button.dart';
import 'package:trading_app/features/market/presentation/widgets/flashing_price.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_change.dart';
import 'package:trading_app/features/trading/application/portfolio_controller.dart';
import 'package:trading_app/features/trading/domain/order.dart';
import 'package:trading_app/features/trading/domain/order_rejection.dart';
import 'package:trading_app/features/trading/domain/portfolio.dart';
import 'package:trading_app/features/trading/domain/portfolio_engine.dart';
import 'package:trading_app/features/trading/domain/quantity_input.dart';
import 'package:trading_app/features/trading/presentation/order_confirmation_screen.dart';

/// Buy/Sell ticket for a simulated market order on one instrument.
///
/// The LTP, projected order value and every balance/holding check update
/// live as prices tick. Validation runs on every change and is shown
/// inline; submit is only enabled when the order would be accepted at the
/// current price. The order itself fills at the LTP at the moment it is
/// processed (see [PortfolioController.placeMarketOrder]).
class OrderTicketScreen extends StatefulWidget {
  const OrderTicketScreen({
    super.key,
    required this.symbol,
    this.initialSide = OrderSide.buy,
  });

  final String symbol;
  final OrderSide initialSide;

  static Future<void> open(
    BuildContext context,
    String symbol, {
    OrderSide side = OrderSide.buy,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OrderTicketScreen(symbol: symbol, initialSide: side),
      ),
    );
  }

  @override
  State<OrderTicketScreen> createState() => _OrderTicketScreenState();
}

class _OrderTicketScreenState extends State<OrderTicketScreen> {
  late OrderSide _side = widget.initialSide;
  final TextEditingController _quantity = TextEditingController(text: '1');
  bool _submitting = false;
  String? _submitError;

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

  QuantityInput get _parsedQuantity => QuantityInput.parse(_quantity.text);

  void _onQuantityChanged() {
    // Rebuild for the new value; clear a stale submit error.
    setState(() => _submitError = null);
  }

  void _step(int delta) {
    final current = switch (_parsedQuantity) {
      ValidQuantity(:final value) => value,
      InvalidQuantityInput() => 0,
    };
    final next = math.max(1, math.min(OrderLimits.maxQuantity, current + delta));
    final text = '$next';
    _quantity.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _selectSide(OrderSide side) {
    setState(() {
      _side = side;
      _submitError = null;
    });
  }

  Future<void> _submit(int quantity) async {
    if (_submitting) return; // guards against double taps
    final portfolio = AppScope.of(context).portfolio;
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      final order = await portfolio.placeMarketOrder(
        symbol: widget.symbol,
        side: _side,
        quantity: quantity,
      );
      if (!mounted) return;
      unawaited(
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => OrderConfirmationScreen(order: order)),
        ),
      );
    } on OrderRejection catch (rejection) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = rejection.message;
      });
    } catch (error) {
      debugPrint('Unexpected order failure: $error');
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = 'Something went wrong. The order was not placed.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final stock = StockUniverse.bySymbol(widget.symbol);
    final quote = services.quotes.listenable(widget.symbol);
    final theme = Theme.of(context);
    final parsed = _parsedQuantity;
    final quantity = parsed is ValidQuantity ? parsed.value : null;
    // Everything below the inputs depends on the live price, the wallet and
    // whether the feed is live; rebuild just those parts when they change.
    final live = Listenable.merge([quote, services.portfolio, services.quotes.isLive]);

    TicketCheck check() => TicketCheck.evaluate(
          portfolio: services.portfolio.portfolio,
          symbol: widget.symbol,
          side: _side,
          quantity: quantity,
          ltp: quote.value.ltp,
          feedLive: services.quotes.isLive.value,
        );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(stock.symbol),
            Text(
              stock.name,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
        actions: const [FeedStatusButton(), SizedBox(width: 8)],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _LiveQuoteCard(quote: quote),
          const SizedBox(height: 16),
          SegmentedButton<OrderSide>(
            key: const Key('side-selector'),
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: OrderSide.buy, label: Text('Buy')),
              ButtonSegment(value: OrderSide.sell, label: Text('Sell')),
            ],
            selected: {_side},
            onSelectionChanged: _submitting ? null : (selection) => _selectSide(selection.first),
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: _sideColor(context, _side).withValues(alpha: 0.16),
              selectedForegroundColor: _sideColor(context, _side),
            ),
          ),
          const SizedBox(height: 20),
          _QuantityField(
            controller: _quantity,
            enabled: !_submitting,
            errorText: parsed is InvalidQuantityInput ? parsed.message : null,
            onStep: _step,
          ),
          const SizedBox(height: 4),
          Text(
            'Market order: fills at the last traded price when you submit.',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          ListenableBuilder(
            listenable: live,
            builder: (context, _) => _OrderSummary(
              side: _side,
              symbol: widget.symbol,
              quantity: quantity,
              ltp: quote.value.ltp,
              portfolio: services.portfolio.portfolio,
              check: check(),
            ),
          ),
          if (_submitError != null) ...[
            const SizedBox(height: 12),
            InlineMessage.error(_submitError!, key: const Key('submit-error')),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: ListenableBuilder(
            listenable: live,
            builder: (context, _) {
              final result = check();
              final canSubmit = !_submitting && quantity != null && result.rejection == null;
              final color = _sideColor(context, _side);
              final onColor = ThemeData.estimateBrightnessForColor(color) == Brightness.dark
                  ? Colors.white
                  : Colors.black;
              final orderValue = result.orderValue;
              return FilledButton(
                key: const Key('submit-order'),
                style: FilledButton.styleFrom(
                  backgroundColor: color,
                  foregroundColor: onColor,
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: canSubmit ? () => _submit(quantity) : null,
                child: _submitting
                    ? SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: onColor),
                      )
                    : Text(
                        orderValue == null
                            ? '${_side == OrderSide.buy ? 'Buy' : 'Sell'} ${widget.symbol}'
                            : '${_side == OrderSide.buy ? 'Buy' : 'Sell'} '
                                '${MoneyFormat.quantity(quantity!)} ${widget.symbol} · '
                                '${MoneyFormat.format(orderValue)}',
                        style: const TextStyle(fontWeight: FontWeight.w600).tabular,
                      ),
              );
            },
          ),
        ),
      ),
    );
  }
}

Color _sideColor(BuildContext context, OrderSide side) {
  final colors = MarketColors.of(context);
  return side == OrderSide.buy ? colors.gain : colors.loss;
}

/// Result of checking the ticket against the current price and wallet.
@immutable
class TicketCheck {
  const TicketCheck({required this.orderValue, required this.rejection});

  factory TicketCheck.evaluate({
    required Portfolio portfolio,
    required String symbol,
    required OrderSide side,
    required int? quantity,
    required Money ltp,
    required bool feedLive,
  }) {
    if (quantity == null) return const TicketCheck(orderValue: null, rejection: null);
    final rejection = !feedLive
        ? const FeedUnavailable()
        : OrderValidator.validate(
            portfolio: portfolio,
            symbol: symbol,
            side: side,
            quantity: quantity,
            price: ltp,
          );
    return TicketCheck(orderValue: ltp * quantity, rejection: rejection);
  }

  /// Quantity × current LTP, or null while the quantity is invalid.
  final Money? orderValue;

  /// Why submit is blocked right now, if it is.
  final OrderRejection? rejection;
}

class _LiveQuoteCard extends StatelessWidget {
  const _LiveQuoteCard({required this.quote});

  final ValueListenable<Quote> quote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('LAST TRADED PRICE', style: theme.textTheme.labelSmall?.copyWith(letterSpacing: 0.6)),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FlashingPrice(
                  key: const ValueKey('ticket-ltp'),
                  quote: quote,
                  showCurrencySymbol: true,
                  style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: QuoteChange(quote: quote, style: theme.textTheme.bodyMedium),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ValueListenableBuilder<Quote>(
              valueListenable: quote,
              builder: (context, current, _) => Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  Text('Open ${MoneyFormat.format(current.open, symbol: false)}', style: muted.tabular),
                  Text('High ${MoneyFormat.format(current.high, symbol: false)}', style: muted.tabular),
                  Text('Low ${MoneyFormat.format(current.low, symbol: false)}', style: muted.tabular),
                  Text(
                    'Prev. close ${MoneyFormat.format(current.previousClose, symbol: false)}',
                    style: muted.tabular,
                  ),
                ],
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: IconButton.filledTonal(
            tooltip: 'Decrease quantity',
            onPressed: enabled ? () => onStep(-1) : null,
            icon: const Icon(Icons.remove),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            key: const Key('quantity-field'),
            controller: controller,
            enabled: enabled,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            inputFormatters: [LengthLimitingTextInputFormatter(12)],
            style: Theme.of(context).textTheme.titleMedium.tabular,
            decoration: InputDecoration(
              labelText: 'Quantity (shares)',
              errorText: errorText,
              errorMaxLines: 2,
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: IconButton.filledTonal(
            tooltip: 'Increase quantity',
            onPressed: enabled ? () => onStep(1) : null,
            icon: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }
}

class _OrderSummary extends StatelessWidget {
  const _OrderSummary({
    required this.side,
    required this.symbol,
    required this.quantity,
    required this.ltp,
    required this.portfolio,
    required this.check,
  });

  final OrderSide side;
  final String symbol;
  final int? quantity;
  final Money ltp;
  final Portfolio portfolio;
  final TicketCheck check;

  @override
  Widget build(BuildContext context) {
    final orderValue = check.orderValue;
    final rejection = check.rejection;
    final holding = portfolio.holdings[symbol];
    final rows = <Widget>[
      _SummaryRow(label: 'LTP', value: MoneyFormat.format(ltp)),
      _SummaryRow(
        key: const Key('order-value'),
        label: 'Order value (qty × LTP)',
        value: orderValue == null ? '—' : MoneyFormat.format(orderValue),
        emphasize: true,
      ),
      if (side == OrderSide.buy) ...[
        _SummaryRow(
          key: const Key('available-balance'),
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
          key: const Key('held-quantity'),
          label: 'Shares held',
          value: holding == null
              ? '0'
              : '${MoneyFormat.quantity(holding.quantity)} @ ${MoneyFormat.format(holding.averageCost)}',
        ),
        if (holding != null && orderValue != null && rejection == null)
          _SummaryRow(
            label: 'Est. realised P&L',
            value: MoneyFormat.format(
              orderValue - holding.invested.scaled(quantity!, holding.quantity),
              signed: true,
            ),
          ),
      ],
    ];

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...rows,
            if (rejection != null) ...[
              const SizedBox(height: 8),
              InlineMessage.error(rejection.message, key: const Key('order-error')),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    super.key,
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final valueStyle = (emphasize ? theme.textTheme.titleMedium : theme.textTheme.bodyMedium)
        .tabular
        .copyWith(fontWeight: emphasize ? FontWeight.w600 : null);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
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
