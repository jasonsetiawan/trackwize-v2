import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/settings/app_preferences.dart';

void main() {
  test('a fresh install follows the phone', () {
    expect(AppPreferences.memory().themeMode, ThemeMode.system);
  });

  test('a saved theme is read back', () async {
    final values = <String, String>{};
    await AppPreferences.memory(values).setThemeMode(ThemeMode.dark);
    expect(values, {'theme_mode': 'dark'});
    // As on the next start, from what was saved.
    expect(AppPreferences.memory(values).themeMode, ThemeMode.dark);
  });

  test('an unknown saved name falls back to System', () {
    expect(themeModeFromName('sepia'), ThemeMode.system);
    expect(themeModeFromName(null), ThemeMode.system);
    expect(themeModeFromName('light'), ThemeMode.light);
  });
}
