import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/app_info.dart';

void main() {
  test('appVersion matches pubspec.yaml', () {
    // Flutter (testing): `flutter test` runs from the project folder, so
    // the file can be read by its relative path.
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(
      r'^version:\s*([^+\s]+)',
      multiLine: true,
    ).firstMatch(pubspec)!.group(1);
    expect(appVersion, version);
  });

  test('a test build shows the -dev version', () {
    expect(displayVersion, '$appVersion-dev');
  });
}
