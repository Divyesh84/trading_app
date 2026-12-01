import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/core/utils/money_format.dart';
import 'package:trading_app/core/theme/market_colors.dart';
import 'package:trading_app/core/theme/numeric_text.dart';
import 'package:trading_app/core/shared/widgets/inline_message.dart';
import 'package:trading_app/features/market/domain/entities/feed_status.dart';
import 'package:trading_app/features/market/domain/entities/quote.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/market/presentation/bloc/market_feed_cubit.dart';
import 'package:trading_app/features/market/presentation/widgets/feed_status_button.dart';
import 'package:trading_app/features/market/presentation/widgets/flashing_price.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_builder.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_change.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_row.dart';
import 'package:trading_app/features/market/presentation/widgets/stock_selector_sheet.dart';
import 'package:trading_app/features/trading/application/portfolio_controller.dart';
import 'package:trading_app/features/trading/domain/order.dart';
import 'package:trading_app/features/trading/domain/order_rejection.dart';
import 'package:trading_app/features/trading/domain/portfolio.dart';
import 'package:trading_app/features/trading/domain/portfolio_engine.dart';
import 'package:trading_app/features/trading/domain/quantity_input.dart';
import 'package:trading_app/features/trading/presentation/order_confirmation_screen.dart';

/// Buy/Sell ticket for a simulated market order on one instrument.
///
/// Opened from a watchlist, holdings, market or order row, the stock is
/// pre-filled (and can still be changed); opened from the Trade button it
/// starts blank and the stock is chosen in the form.
///
/// The LTP, projected order value and every balance/holding check update
/// live as prices tick. Validation runs on every change and is shown
/// inline; submit is only enabled when the order would be accepted at the
/// current price. The order itself fills at the LTP at the moment it is
/// processed (see [PortfolioController.placeMarketOrder]).
class OrderTicketScreen extends StatefulWidget {
  const OrderTicketScreen({
    super.key,
    this.symbol,
    this.initialSide = OrderSide.buy,
  });

  /// The pre-filled stock, or null for a blank ticket.
  final String? symbol;
  final OrderSide initialSide;

  static Future<void> open(
    BuildContext context,
    String? symbol, {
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
  late String? _symbol = widget.symbol;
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

  Future<void> _pickStock() async {
    final picked = await showStockSelector(context, selected: _symbol);
    if (picked == null || !mounted) return;
    setState(() {
      _symbol = picked;
      _submitError = null;
    });
  }

  Future<void> _submit(String symbol, int quantity) async {
    if (_submitting) return; // guards against double taps
    final portfolio = AppScope.of(context).portfolio;
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      final order = await portfolio.placeMarketOrder(
        symbol: symbol,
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
    final symbol = _symbol;
    final theme = Theme.of(context);
    final sideColor = _sideColor(context, _side);
    final onSide = _onColor(sideColor);
    final sideWord = _side == OrderSide.buy ? 'Buy' : 'Sell';
    final parsed = _parsedQuantity;
    final quantity = parsed is ValidQuantity ? parsed.value : null;
    // Everything below the inputs depends on the live price, the wallet and
    // whether the feed is live; rebuild just those parts when they change.
    Widget live(Widget Function(BuildContext context, Quote? quote, bool feedLive) builder) =>
        BlocSelector<MarketFeedCubit, FeedStatus, bool>(
          selector: (status) => status.isRunning,
          builder: (context, feedLive) => ListenableBuilder(
            listenable: services.portfolio,
            builder: (context, _) => symbol == null
                ? builder(context, null, feedLive)
                : QuoteBuilder(
                    symbol: symbol,
                    builder: (context, quote) => builder(context, quote, feedLive),
                  ),
          ),
        );

    TicketCheck check(Quote? quote, bool feedLive) => quote == null
        ? const TicketCheck(orderValue: null, rejection: null)
        : TicketCheck.evaluate(
            portfolio: services.portfolio.portfolio,
            symbol: quote.symbol,
            side: _side,
            quantity: quantity,
            ltp: quote.ltp,
            feedLive: feedLive,
          );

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
            symbol: symbol,
            color: sideColor,
            onColor: onSide,
            side: _side,
            onSideChanged: _submitting ? null : _selectSide,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
              children: [
                _StockField(
                  symbol: symbol,
                  enabled: !_submitting,
                  onTap: _pickStock,
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: _QuantityField(
                        controller: _quantity,
                        enabled: !_submitting,
                        errorText: parsed is InvalidQuantityInput ? parsed.message : null,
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
                  live(
                    (context, quote, feedLive) => _OrderSummary(
                      side: _side,
                      symbol: symbol,
                      quantity: quantity,
                      ltp: quote!.ltp,
                      portfolio: services.portfolio.portfolio,
                      check: check(quote, feedLive),
                    ),
                  ),
                if (_submitError != null) ...[
                  const SizedBox(height: 12),
                  InlineMessage.error(_submitError!, key: const Key('submit-error')),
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
            child: live(
              (context, quote, feedLive) {
                final result = check(quote, feedLive);
                final canSubmit = !_submitting && result.rejection == null;
                final orderValue = result.orderValue;
                final muted = theme.textTheme.bodySmall.tabular.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                );
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _side == OrderSide.buy
                                ? 'Required ${orderValue == null ? '—' : MoneyFormat.format(orderValue)}'
                                : 'Proceeds ${orderValue == null ? '—' : MoneyFormat.format(orderValue)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: muted,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            'Available ${MoneyFormat.format(services.portfolio.portfolio.cash)}',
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
                      key: const Key('submit-order'),
                      style: FilledButton.styleFrom(
                        backgroundColor: sideColor,
                        foregroundColor: onSide,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: canSubmit && symbol != null && quantity != null
                          ? () => _submit(symbol, quantity)
                          : null,
                      child: _submitting
                          ? SizedBox.square(
                              dimension: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5, color: onSide),
                            )
                          : Text(
                              symbol == null
                                  ? 'CHOOSE A STOCK'
                                  : quantity == null
                                      ? sideWord.toUpperCase()
                                      : '${sideWord.toUpperCase()} '
                                          '${MoneyFormat.quantity(quantity)} × $symbol',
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
            ),
          ),
        ),
      ),
    );
  }
}

Color _sideColor(BuildContext context, OrderSide side) {
  final colors = MarketColors.of(context);
  return side == OrderSide.buy ? colors.buy : colors.sell;
}

Color _onColor(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.dark ? Colors.white : Colors.black;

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

/// The coloured band under the app bar: live LTP and change, plus the
/// Buy/Sell switch, like a broker's order window header.
class _TicketHeader extends StatelessWidget {
  const _TicketHeader({
    required this.symbol,
    required this.color,
    required this.onColor,
    required this.side,
    required this.onSideChanged,
  });

  /// Null until a stock is chosen.
  final String? symbol;
  final Color color;
  final Color onColor;
  final OrderSide side;
  final ValueChanged<OrderSide>? onSideChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtle = onColor.withValues(alpha: 0.85);
    final symbol = this.symbol;
    return ColoredBox(
      color: color,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: symbol == null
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
                  : QuoteBuilder(
                      symbol: symbol,
                      builder: (context, quote) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FlashingPrice(
                            key: const ValueKey('ticket-ltp'),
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
      key: const Key('side-selector'),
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
      key: const Key('stock-field'),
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
      key: const Key('quantity-field'),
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
    final qty = quantity;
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
        if (holding != null && orderValue != null && qty != null && rejection == null)
          _SummaryRow(
            label: 'Est. realised P&L',
            value: MoneyFormat.format(
              orderValue - holding.invested.scaled(qty, holding.quantity),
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
          InlineMessage.error(rejection.message, key: const Key('order-error')),
        ],
      ],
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
