import 'package:flutter/material.dart';
import 'package:trackwize/core/theme/app_colors.dart';
import 'package:trackwize/core/theme/app_palette.dart';

/// The single place where the app's look is defined: Option 4
/// "Monochrome", in a light and a dark version. The app follows the phone's
/// setting (`ThemeMode.system` in app.dart).
///
/// Widgets never hard-code colours. They read roles: built-in ones from
/// `Theme.of(context).colorScheme` (e.g. `onSurfaceVariant` for secondary
/// text) and Trackwize's own from `AppColors.of(context)` (e.g. `moneyIn`).
//
// Flutter: `abstract final class` with only static members acts as a
// namespace. It cannot be instantiated or subclassed, like a Rust module of
// free functions.
abstract final class AppTheme {
  static const String fontFamily = 'Inter';

  /// `t` of the way from [a] to [b], like mixing paint: 0 is [a], 1 is [b].
  static Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;

  static const Color _white = Color(0xFFFFFFFF);

  // Shared by both modes: the header card and the bottom bar stay dark.
  static final AppColors _shared = AppColors(
    moneyIn: AppPalette.moneyInOnDark,
    moneyOut: AppPalette.moneyOutOnDark,
    header: AppPalette.graphite,
    onHeader: AppPalette.paper,
    onHeaderMuted: _mix(AppPalette.stone, AppPalette.paper, 0.25),
    headerDivider: _mix(AppPalette.graphite, AppPalette.paper, 0.07),
    headerMoneyIn: AppPalette.moneyInOnDark,
    headerMoneyOut: AppPalette.moneyOutOnDark,
    navActive: AppPalette.paper,
    onNavActive: AppPalette.ink,
    // Dark sheets are graphite, so their tiles are a shade lighter.
    sheetTile: _mix(AppPalette.graphite, AppPalette.paper, 0.08),
  );

  static ThemeData dark() {
    // Flutter: a ColorScheme names colours by role, not by hue. `surface` is
    // the background, `onSurface` the text on it, `primary` the main action
    // colour (buttons), `onPrimary` the text on a button, and so on. Material
    // widgets pick their colours from these roles automatically.
    final scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppPalette.paper,
      onPrimary: AppPalette.ink,
      secondary: AppPalette.stone,
      onSecondary: AppPalette.ink,
      error: AppPalette.moneyOutOnDark,
      onError: AppPalette.ink,
      // The tinted tile behind the trash icon on the delete sheet.
      errorContainer: _mix(
        AppPalette.graphite,
        AppPalette.moneyOutOnDark,
        0.18,
      ),
      onErrorContainer: AppPalette.moneyOutOnDark,
      surface: AppPalette.ink,
      onSurface: AppPalette.paper,
      // Secondary text. The grey is lightened a little so it stays readable
      // on the cards, not just on the black background.
      onSurfaceVariant: _mix(AppPalette.stone, AppPalette.paper, 0.15),
      surfaceContainerLowest: AppPalette.ink,
      surfaceContainerLow: _mix(AppPalette.ink, AppPalette.graphite, 0.5),
      surfaceContainer: AppPalette.graphite,
      surfaceContainerHigh: _mix(AppPalette.graphite, AppPalette.paper, 0.08),
      surfaceContainerHighest: _mix(
        AppPalette.graphite,
        AppPalette.paper,
        0.14,
      ),
      outline: _mix(AppPalette.graphite, AppPalette.paper, 0.3),
      outlineVariant: _mix(AppPalette.graphite, AppPalette.paper, 0.12),
    );
    // Sheets are card-coloured on the black background.
    return _build(scheme, _shared, sheet: scheme.surfaceContainer);
  }

  static ThemeData light() {
    final background = _mix(AppPalette.paper, _white, 0.6);
    final scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppPalette.ink,
      onPrimary: _white,
      secondary: _mix(AppPalette.stone, AppPalette.ink, 0.4),
      onSecondary: _white,
      error: AppPalette.moneyOutOnLight,
      onError: _white,
      errorContainer: _mix(_white, AppPalette.moneyOutOnLight, 0.1),
      onErrorContainer: AppPalette.moneyOutOnLight,
      surface: background,
      onSurface: AppPalette.ink,
      onSurfaceVariant: _mix(AppPalette.stone, AppPalette.ink, 0.4),
      surfaceContainerLowest: _white,
      surfaceContainerLow: _white,
      surfaceContainer: _white,
      surfaceContainerHigh: _mix(_white, AppPalette.ink, 0.05),
      surfaceContainerHighest: _mix(_white, AppPalette.ink, 0.08),
      outline: _mix(_white, AppPalette.ink, 0.3),
      outlineVariant: _mix(_white, AppPalette.ink, 0.08),
    );
    return _build(
      scheme,
      _shared.copyWith(
        moneyIn: AppPalette.moneyInOnLight,
        moneyOut: AppPalette.moneyOutOnLight,
        sheetTile: _white,
      ),
      // Sheets take the warm background, so the white cards on them stand
      // out.
      sheet: scheme.surface,
    );
  }

  /// Icons drawn on an account's own colour (its badge). The account
  /// colours are all dark enough for white.
  static const Color onAccount = _white;

  /// The tick on a category's colour swatch. The category colours are all
  /// light, so it's ink.
  static const Color onCategorySwatch = AppPalette.ink;

  /// A category's colour as an icon colour. On dark cards the stored colour
  /// is used as it is; on white cards it is darkened so it stays visible.
  static Color categoryInk(Color color, Brightness brightness) =>
      brightness == Brightness.dark
      ? color
      : _mix(color, const Color(0xFF000000), 0.4);

  /// A category's colour in a chart (the donut, the share bars). On white
  /// cards it is deepened a little, so pale ones (Snacks) stay visible.
  static Color categoryChart(Color color, Brightness brightness) =>
      brightness == Brightness.dark
      ? color
      : _mix(color, const Color(0xFF000000), 0.12);

  // Sizes and weights from the approved mockup. Only the styles the app uses
  // are set; Flutter fills the rest of the TextTheme with its defaults.
  //
  // Flutter: widgets read these as `Theme.of(context).textTheme.titleSmall`,
  // and can adjust one with `.copyWith(color: ...)`. The names are Material
  // roles (display > headline > title > body > label), not fixed sizes.
  static const TextTheme _text = TextTheme(
    // The month's net amount.
    displaySmall: TextStyle(
      fontSize: 36,
      height: 42 / 36,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.08,
    ),
    // The amount being typed in the form.
    displayMedium: TextStyle(
      fontSize: 46,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.38,
    ),
    // Screen titles ("December 2026").
    headlineSmall: TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.44,
    ),
    titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
    // Amounts on the header card.
    titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    // A row's title and amount.
    titleSmall: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    bodyMedium: TextStyle(fontSize: 15, height: 22 / 15),
    // A row's second line.
    bodySmall: TextStyle(fontSize: 12),
    // Day headers.
    labelMedium: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
  );

  static ThemeData _build(
    ColorScheme scheme,
    AppColors colors, {
    required Color sheet,
  }) => ThemeData(
    colorScheme: scheme,
    fontFamily: fontFamily,
    textTheme: _text,
    scaffoldBackgroundColor: scheme.surface,
    // Flutter: component themes set the defaults for one kind of widget
    // app-wide, here every bottom sheet (account picker, delete).
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: sheet,
      dragHandleColor: scheme.outlineVariant,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
    ),
    // The app's snack bars say something went wrong (a missing field, a
    // failed save), so they carry a hint of red, rounded like the cards.
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.errorContainer,
      contentTextStyle: _text.bodyMedium?.copyWith(
        fontFamily: fontFamily,
        color: scheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(20)),
        side: BorderSide(color: scheme.error.withValues(alpha: 0.4)),
      ),
      elevation: 0,
    ),
    extensions: [colors],
  );
}
