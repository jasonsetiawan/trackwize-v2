import 'package:flutter/material.dart';

/// The single place where the app's look is defined.
///
/// Material 3 derives a complete, accessible colour palette from one seed
/// colour, so changing [_seed] restyles the whole app.
//
// Flutter: `abstract final class` with only static members acts as a
// namespace. It cannot be instantiated or subclassed, like a Rust module of
// free functions.
abstract final class AppTheme {
  static const Color _seed = Color(0xFF00897B); // teal

  static ThemeData light() =>
      ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: _seed));

  static ThemeData dark() => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.dark,
    ),
  );
}
