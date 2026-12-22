import 'package:flutter/material.dart';

/// Colour roles of Trackwize that Material's [ColorScheme] has no slot for.
///
/// Read them in a widget with `AppColors.of(context).moneyIn`.
//
// Flutter: a `ThemeExtension` adds your own fields to `ThemeData`, next to
// the built-in `colorScheme`. Flutter keeps one per theme (light and dark)
// and hands out the active one, so a widget never checks the mode itself.
// `copyWith` and `lerp` are required: `lerp` lets Flutter animate smoothly
// when the phone switches between light and dark.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.moneyIn,
    required this.moneyOut,
    required this.header,
    required this.onHeader,
    required this.onHeaderMuted,
    required this.headerDivider,
    required this.headerMoneyIn,
    required this.headerMoneyOut,
    required this.headerShareEnd,
    required this.navActive,
    required this.onNavActive,
  });

  /// Income amounts. Green, and used for nothing else.
  final Color moneyIn;

  /// Expense amounts. Red, and used for nothing else.
  final Color moneyOut;

  /// The month's header card and the floating bottom bar: dark in both
  /// modes.
  final Color header;

  /// Text and icons on [header].
  final Color onHeader;

  /// Secondary text on [header].
  final Color onHeaderMuted;

  /// The thin line inside [header] that sets Income / Spent apart.
  final Color headerDivider;

  /// Income and expense markers on [header]. Unlike [moneyIn] and
  /// [moneyOut], these don't change with the mode, because [header] doesn't.
  final Color headerMoneyIn;
  final Color headerMoneyOut;

  /// The share bar on Portfolio's total card shades its slices from
  /// [onHeader] (the largest account) to this (the smallest).
  final Color headerShareEnd;

  /// The active tab's pill in the bottom bar, and the text on it.
  final Color navActive;
  final Color onNavActive;

  /// The active theme's colours.
  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>()!;

  @override
  AppColors copyWith({
    Color? moneyIn,
    Color? moneyOut,
    Color? header,
    Color? onHeader,
    Color? onHeaderMuted,
    Color? headerDivider,
    Color? headerMoneyIn,
    Color? headerMoneyOut,
    Color? headerShareEnd,
    Color? navActive,
    Color? onNavActive,
  }) => AppColors(
    moneyIn: moneyIn ?? this.moneyIn,
    moneyOut: moneyOut ?? this.moneyOut,
    header: header ?? this.header,
    onHeader: onHeader ?? this.onHeader,
    onHeaderMuted: onHeaderMuted ?? this.onHeaderMuted,
    headerDivider: headerDivider ?? this.headerDivider,
    headerMoneyIn: headerMoneyIn ?? this.headerMoneyIn,
    headerMoneyOut: headerMoneyOut ?? this.headerMoneyOut,
    headerShareEnd: headerShareEnd ?? this.headerShareEnd,
    navActive: navActive ?? this.navActive,
    onNavActive: onNavActive ?? this.onNavActive,
  );

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      moneyIn: mix(moneyIn, other.moneyIn),
      moneyOut: mix(moneyOut, other.moneyOut),
      header: mix(header, other.header),
      onHeader: mix(onHeader, other.onHeader),
      onHeaderMuted: mix(onHeaderMuted, other.onHeaderMuted),
      headerDivider: mix(headerDivider, other.headerDivider),
      headerMoneyIn: mix(headerMoneyIn, other.headerMoneyIn),
      headerMoneyOut: mix(headerMoneyOut, other.headerMoneyOut),
      headerShareEnd: mix(headerShareEnd, other.headerShareEnd),
      navActive: mix(navActive, other.navActive),
      onNavActive: mix(onNavActive, other.onNavActive),
    );
  }
}
