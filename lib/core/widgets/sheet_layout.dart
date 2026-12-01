import 'package:material_ui/material_ui.dart';

/// The page body used by every tab, in the broker-app style:
///
/// ```
///  ┌──────────────────────────────┐
///  │ [header]  (tinted)           │  ← scaffold background colour
///  │   ╭──[floating]───────────╮  │  ← e.g. the search bar, straddling
///  │ ╭─┴───────────────────────┴─╮│     the sheet's top edge
///  │ │ [child]  (white sheet)     ││
///  │ │                            ││
/// ```
///
/// The sheet has rounded top corners, and scrolling content is clipped to
/// them. Ink splashes from rows inside [child] paint on the sheet.
class SheetLayout extends StatelessWidget {
  const SheetLayout({
    super.key,
    this.header,
    this.floating,
    required this.child,
  });

  /// Sits on the tinted background above the sheet (summary cards, tabs).
  final Widget? header;

  /// Straddles the sheet's top edge. Should be about [floatingHeight] tall.
  final Widget? floating;

  /// The sheet's content (usually a scrolling list).
  final Widget child;

  static const double radius = 20;

  /// Height the [floating] widget is laid out to; the sheet starts at its
  /// vertical midpoint.
  static const double floatingHeight = 60;

  @override
  Widget build(BuildContext context) {
    final header = this.header;
    final floating = this.floating;
    const topRadius = BorderRadius.vertical(top: Radius.circular(radius));

    return Column(
      children: [
        if (header != null) header,
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                top: floating == null ? 0 : floatingHeight / 2,
                child: const _SheetBackground(),
              ),
              Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                    if (floating != null) SizedBox(height: floatingHeight, child: floating),
                    Expanded(
                      // No opaque box here: ink is painted beneath a
                      // Material's children, so the white comes from
                      // _SheetBackground behind this transparent Material.
                      child: ClipRRect(
                        borderRadius: floating == null ? topRadius : BorderRadius.zero,
                        child: child,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SheetBackground extends StatelessWidget {
  const _SheetBackground();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(SheetLayout.radius)),
      ),
    );
  }
}
