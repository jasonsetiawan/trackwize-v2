import 'package:flutter/material.dart';
import 'package:trackwize/core/theme/app_theme.dart';
import 'package:trackwize/features/home/home_screen.dart';

/// Root widget: app-wide configuration (theme, first screen).
//
// Flutter: this is a StatelessWidget because it owns no data that changes over
// time. It only describes configuration. Treat `build()` as a pure function
// (inputs -> widget tree). Flutter may call it many times, so keep it cheap and
// free of side effects. Use a StatefulWidget only when the widget itself must
// remember something that changes, such as a text field's content or an
// animation.
class TrackwizeApp extends StatelessWidget {
  // Flutter: a `const` constructor lets Flutter reuse one instance across
  // rebuilds instead of allocating a new one (similar to a constexpr object in
  // C++). `super.key` forwards the optional Key, which Flutter uses to match old
  // and new widgets when lists are reordered.
  const TrackwizeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trackwize',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      // Follows the phone's light/dark system setting.
      themeMode: ThemeMode.system,
      home: const HomeScreen(),
    );
  }
}
