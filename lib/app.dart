import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/router/app_router.dart';
import 'package:trackwize/core/settings/app_preferences.dart';
import 'package:trackwize/core/theme/app_theme.dart';

/// Root widget: app-wide configuration (theme, navigation).
//
// Flutter (Riverpod): a ConsumerWidget is a StatelessWidget whose `build`
// also gets a `ref`, the handle for reading providers. `ref.watch` reads a
// provider and rebuilds this widget if its value changes. (`ref.read`, by
// contrast, reads once without subscribing; use it in callbacks such as
// onPressed, never in build.)
//
// Treat `build()` as a pure function (inputs -> widget tree). Flutter may
// call it many times, so keep it cheap and free of side effects.
class TrackwizeApp extends ConsumerWidget {
  // Flutter: a `const` constructor lets Flutter reuse one instance across
  // rebuilds instead of allocating a new one (similar to a constexpr object in
  // C++). `super.key` forwards the optional Key, which Flutter uses to match old
  // and new widgets when lists are reordered.
  const TrackwizeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Flutter (go_router): `MaterialApp.router` hands navigation to the
    // router instead of a single `home` screen.
    return MaterialApp.router(
      title: 'Trackwize',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      // System (follow the phone), Light or Dark, from Settings.
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
