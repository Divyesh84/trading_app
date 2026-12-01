import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/core/utils/money_format.dart';
import 'package:trading_app/core/theme/market_colors.dart';
import 'package:trading_app/core/theme/numeric_text.dart';
import 'package:trading_app/features/market/domain/quote.dart';

/// A last-traded-price cell that briefly flashes green when the price
/// ticks up and red when it ticks down.
///
/// It subscribes to exactly one instrument's quote and nothing else, so a
/// tick elsewhere never rebuilds it. The text is built once per price
/// change; the fading highlight is drawn by an [AnimatedBuilder] that
/// reuses the cached text child, so the flash costs a repaint, not a
/// relayout of the row.
class FlashingPrice extends StatefulWidget {
  const FlashingPrice({
    super.key,
    required this.quote,
    this.style,
    this.showCurrencySymbol = false,
    this.colorByChange = false,
    this.flash = true,
  });

  final ValueListenable<Quote> quote;
  final TextStyle? style;
  final bool showCurrencySymbol;

  /// Colour the price green/red by its change since the previous close,
  /// as broker watchlists do.
  final bool colorByChange;

  /// Set false where a coloured background would clash with the green/red
  /// highlight (the order ticket header); the price still updates live.
  final bool flash;

  @override
  State<FlashingPrice> createState() => FlashingPriceState();
}

enum _Flash { none, up, down }

class FlashingPriceState extends State<FlashingPrice> with SingleTickerProviderStateMixin {
  static const Duration flashDuration = Duration(milliseconds: 600);

  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: flashDuration,
    value: 1, // 1 = fully faded (no highlight)
  );
  late Money _price;
  _Flash _flash = _Flash.none;
  int _builds = 0;

  /// How many times [build] has run; lets tests prove that a tick on one
  /// instrument doesn't rebuild another instrument's cell.
  @visibleForTesting
  int get debugBuildCount => _builds;

  @visibleForTesting
  bool? get lastMoveWasUp => switch (_flash) {
        _Flash.none => null,
        _Flash.up => true,
        _Flash.down => false,
      };

  @override
  void initState() {
    super.initState();
    _price = widget.quote.value.ltp;
    widget.quote.addListener(_onQuote);
  }

  @override
  void didUpdateWidget(covariant FlashingPrice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quote != widget.quote) {
      // Rebound to a different instrument (e.g. a recycled row): show its
      // current price straight away and don't flash a meaningless "move".
      oldWidget.quote.removeListener(_onQuote);
      widget.quote.addListener(_onQuote);
      _price = widget.quote.value.ltp;
      _flash = _Flash.none;
      _fade.value = 1;
    }
  }

  @override
  void dispose() {
    widget.quote.removeListener(_onQuote);
    _fade.dispose();
    super.dispose();
  }

  void _onQuote() {
    final next = widget.quote.value.ltp;
    if (next == _price) return;
    setState(() {
      _flash = next > _price ? _Flash.up : _Flash.down;
      _price = next;
    });
    if (widget.flash) _fade.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    _builds++;
    final colors = MarketColors.of(context);
    final highlight = switch (_flash) {
      _Flash.up => colors.gain,
      _Flash.down => colors.loss,
      _Flash.none => Colors.transparent,
    };
    final textColor = widget.colorByChange
        ? colors.forAmount(_price - widget.quote.value.previousClose)
        : widget.style?.color;
    final text = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      child: Text(
        MoneyFormat.format(_price, symbol: widget.showCurrencySymbol),
        style: widget.style.tabular.copyWith(color: textColor),
        maxLines: 1,
        softWrap: false,
      ),
    );
    if (!widget.flash) return text;
    return AnimatedBuilder(
      animation: _fade,
      child: text,
      builder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: highlight.withValues(alpha: 0.22 * (1 - _fade.value)),
          borderRadius: BorderRadius.circular(4),
        ),
        child: child,
      ),
    );
  }
}
