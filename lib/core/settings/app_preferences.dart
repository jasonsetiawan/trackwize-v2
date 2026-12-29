import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app's own settings, which belong to the phone rather than to the
/// money data: kept by `shared_preferences` in a small file beside the
/// database, so they aren't part of a backup (M6).
///
/// It wraps two functions instead of the package's class, so tests can use
/// [AppPreferences.memory] without a phone or a plugin.
class AppPreferences {
  AppPreferences._(this._read, this._write);

  /// Loads the saved settings from the phone. Called once, in `main`.
  static Future<AppPreferences> load() async {
    // Flutter: SharedPreferencesWithCache reads everything once (async),
    // then answers reads synchronously from memory, so `build` never
    // waits. Writes go to memory at once and to disk in the background.
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: {_themeKey, _lastBackupAtKey, _lastBackupFileKey},
      ),
    );
    return AppPreferences._(prefs.getString, prefs.setString);
  }

  /// Settings kept only in memory, starting from [values]: for tests.
  factory AppPreferences.memory([Map<String, String>? values]) {
    final map = values ?? {};
    return AppPreferences._((key) => map[key], (key, value) async {
      map[key] = value;
    });
  }

  static const _themeKey = 'theme_mode';

  final String? Function(String key) _read;
  final Future<void> Function(String key, String value) _write;

  /// Light, dark, or following the phone (the default on a fresh install).
  ThemeMode get themeMode => themeModeFromName(_read(_themeKey));

  Future<void> setThemeMode(ThemeMode mode) => _write(_themeKey, mode.name);

  static const _lastBackupAtKey = 'last_backup_at';
  static const _lastBackupFileKey = 'last_backup_file';

  /// The latest backup saved from this phone, or null if there was none.
  /// Kept here rather than in the database, so restoring an older backup
  /// can't make the last backup look older than it is.
  LastBackup? get lastBackup {
    final seconds = int.tryParse(_read(_lastBackupAtKey) ?? '');
    final fileName = _read(_lastBackupFileKey);
    if (seconds == null || fileName == null) return null;
    return LastBackup(
      at: DateTime.fromMillisecondsSinceEpoch(seconds * 1000),
      fileName: fileName,
    );
  }

  Future<void> setLastBackup(LastBackup backup) async {
    await _write(_lastBackupFileKey, backup.fileName);
    await _write(
      _lastBackupAtKey,
      '${backup.at.millisecondsSinceEpoch ~/ 1000}',
    );
  }
}

/// When the latest backup was saved, and the file's name.
class LastBackup {
  const LastBackup({required this.at, required this.fileName});

  final DateTime at;
  final String fileName;
}

/// The [ThemeMode] saved as [name]; System for nothing saved yet, or for a
/// name this version doesn't know.
ThemeMode themeModeFromName(String? name) =>
    ThemeMode.values.asNameMap()[name] ?? ThemeMode.system;

/// The loaded settings. `main` supplies them (see [AppPreferences.load]),
/// and tests an in-memory copy.
//
// Flutter (Riverpod): a provider that throws until it's overridden is the
// usual way to hand in something loaded before the app starts, like
// passing a constructed dependency into `main`'s object graph.
final appPreferencesProvider = Provider<AppPreferences>(
  (ref) => throw StateError('appPreferencesProvider is set in main()'),
);

/// The theme picked in Settings › Appearance.
class ThemeModeSetting extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.watch(appPreferencesProvider).themeMode;

  /// Applies [mode] at once and saves it for the next start.
  Future<void> set(ThemeMode mode) {
    state = mode;
    return ref.read(appPreferencesProvider).setThemeMode(mode);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeSetting, ThemeMode>(
  ThemeModeSetting.new,
);

/// The latest backup, for Settings and Backup & export.
class LastBackupSetting extends Notifier<LastBackup?> {
  @override
  LastBackup? build() => ref.watch(appPreferencesProvider).lastBackup;

  /// Shows [backup] at once and saves it for the next start.
  Future<void> set(LastBackup backup) {
    state = backup;
    return ref.read(appPreferencesProvider).setLastBackup(backup);
  }
}

final lastBackupProvider = NotifierProvider<LastBackupSetting, LastBackup?>(
  LastBackupSetting.new,
);
