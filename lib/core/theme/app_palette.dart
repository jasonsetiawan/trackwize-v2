import 'package:flutter/painting.dart';

/// The four colours of the approved design, Option 4 "Monochrome" (see
/// docs/milestones/m3-transactions-ui.md). Everything else in the theme is
/// derived from these, so trying another palette means editing only this
/// file. The theme tests check that every text colour stays readable.
abstract final class AppPalette {
  /// Near-black: the dark-mode background, and text and buttons in light
  /// mode.
  static const Color ink = Color(0xFF050505);

  /// Cards, the header card and the floating bar (dark in both modes).
  static const Color graphite = Color(0xFF242424);

  /// Warm grey: secondary text and icons.
  static const Color stone = Color(0xFF8B8589);

  /// Warm off-white: dark-mode text and buttons.
  static const Color paper = Color(0xFFEAE6E1);

  // Not part of the palette: the only colours with a meaning. Red and green
  // are for money only (M3 design rule). Each background needs its own
  // shade to stay readable.
  static const Color moneyInOnDark = Color(0xFF81C995);
  static const Color moneyOutOnDark = Color(0xFFF28B82);
  static const Color moneyInOnLight = Color(0xFF1E7B34);
  static const Color moneyOutOnLight = Color(0xFFB3261E);
}
