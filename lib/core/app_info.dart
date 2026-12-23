import 'package:flutter/foundation.dart';

/// The app's version, as in `pubspec.yaml` (a test keeps the two equal).
const String appVersion = '2.0.0';

/// The version as Settings shows it: `2.0.0`, or `2.0.0-dev` in a debug
/// build.
//
// Flutter: `kReleaseMode` is a compile-time constant, true only in a
// release build (`flutter build apk`), like a Rust `cfg!(not(debug_assertions))`.
String get displayVersion => kReleaseMode ? appVersion : '$appVersion-dev';
