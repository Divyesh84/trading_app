import 'dart:ui' show FontFeature;

import 'package:flutter/painting.dart';

/// Tabular (fixed-width) figures: every digit has the same advance width,
/// so prices don't make columns jitter sideways as they tick.
const List<FontFeature> kTabularFigures = [FontFeature.tabularFigures()];

extension NumericTextStyle on TextStyle? {
  /// This style with tabular figures, for any text that shows numbers.
  TextStyle get tabular =>
      (this ?? const TextStyle()).copyWith(fontFeatures: kTabularFigures);
}
