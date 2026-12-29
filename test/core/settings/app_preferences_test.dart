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

  test('no backup yet, then the latest one is read back', () async {
    final values = <String, String>{};
    expect(AppPreferences.memory(values).lastBackup, isNull);

    await AppPreferences.memory(values).setLastBackup(
      LastBackup(
        at: DateTime(2026, 12, 24, 21, 10),
        fileName: 'trackwize-backup-2026-12-24.json',
      ),
    );
    final last = AppPreferences.memory(values).lastBackup!;
    expect(last.at, DateTime(2026, 12, 24, 21, 10));
    expect(last.fileName, 'trackwize-backup-2026-12-24.json');
  });

  test('a half-saved backup record reads as none', () {
    expect(
      AppPreferences.memory({'last_backup_file': 'a.json'}).lastBackup,
      isNull,
    );
    expect(
      AppPreferences.memory({
        'last_backup_at': 'soon',
        'last_backup_file': 'a.json',
      }).lastBackup,
      isNull,
    );
  });
}
