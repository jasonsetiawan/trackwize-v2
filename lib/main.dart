import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/app.dart';

/// App entry point, like `main()` in C++/Rust.
///
/// `runApp` takes the root widget, inflates it into the element tree and
/// attaches it to the screen.
void main() {
  // Flutter (Riverpod): ProviderScope holds the state of every provider
  // (database, repositories, ...). It must wrap the whole app, so that any
  // widget below it can read providers through `ref`.
  runApp(const ProviderScope(child: TrackwizeApp()));
}
