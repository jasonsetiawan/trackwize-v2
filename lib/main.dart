import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/app.dart';
import 'package:trackwize/core/settings/app_preferences.dart';

/// App entry point, like `main()` in C++/Rust.
///
/// `runApp` takes the root widget, inflates it into the element tree and
/// attaches it to the screen.
Future<void> main() async {
  // Flutter: plugins (here shared_preferences) talk to Android through the
  // engine, which must be set up before `runApp` when `main` awaits first.
  WidgetsFlutterBinding.ensureInitialized();
  // Loaded before the first frame, so a dark theme picked in Settings
  // doesn't flash light on start.
  final preferences = await AppPreferences.load();

  // Flutter (Riverpod): ProviderScope holds the state of every provider
  // (database, repositories, ...). It must wrap the whole app, so that any
  // widget below it can read providers through `ref`.
  runApp(
    ProviderScope(
      overrides: [appPreferencesProvider.overrideWithValue(preferences)],
      child: const TrackwizeApp(),
    ),
  );
}
