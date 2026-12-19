import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/db/app_database.dart';

// Flutter (Riverpod): a provider is a lazily created, app-wide value, like a
// dependency-injection container entry. Widgets and other providers ask for
// it with `ref.watch(appDatabaseProvider)` instead of reaching for a global.
// Tests swap it for an in-memory database with
// `appDatabaseProvider.overrideWithValue(...)`.
//
// `Provider` is the simplest kind: it builds one value and keeps it. It is
// created on first use, so the database file isn't opened until a screen
// needs data.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  // drift_flutter picks the platform's app-data folder and opens
  // `trackwize.sqlite` there, on a background isolate (thread).
  final db = AppDatabase(driftDatabase(name: 'trackwize'));
  // Like a destructor (Rust `Drop`): runs when the provider is thrown away.
  ref.onDispose(db.close);
  return db;
});
