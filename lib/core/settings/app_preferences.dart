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
        allowList: {_themeKey},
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
