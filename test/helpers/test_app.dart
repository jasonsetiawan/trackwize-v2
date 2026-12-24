import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/db/database_provider.dart';
import 'package:trackwize/core/settings/app_preferences.dart';
import 'package:trackwize/core/time/clock.dart';

import 'test_database.dart';

/// "Now" in widget tests: Sunday 20 December 2026, 09:00.
final DateTime testNow = DateTime(2026, 12, 20, 9);

/// Provider overrides for a widget test: [db] instead of the real database
/// file, a clock fixed at [testNow], and settings kept in memory ([prefs],
/// or fresh ones as on a new install).
//
// Flutter (Riverpod): `ProviderScope(overrides: ...)` swaps providers for
// everything below it, like injecting fakes into a constructor.
List<Override> testOverrides(AppDatabase db, {AppPreferences? prefs}) => [
  appDatabaseProvider.overrideWithValue(db),
  clockProvider.overrideWithValue(() => testNow),
  appPreferencesProvider.overrideWithValue(prefs ?? AppPreferences.memory()),
];

/// A widget test with a fresh in-memory database, passed to [body]. Its
/// seeded accounts start with [openingBalance] (see `openTestDatabase`).
///
/// Afterwards it removes the widgets and closes the database.
/// Text cursors don't blink (see below). Drift closes
/// live queries on zero-length timers, and Flutter fails a test that ends
/// with a timer still pending.
void testWidgetsWithDb(
  String description,
  Future<void> Function(WidgetTester tester, AppDatabase db) body, {
  int openingBalance = testOpeningBalance,
}) {
  testWidgets(description, (tester) async {
    // A focused field's cursor blinks forever, so `pumpAndSettle` would
    // never see the screen settle. Tests use a steady cursor instead.
    EditableText.debugDeterministicCursor = true;
    final db = openTestDatabase(openingBalance: openingBalance);
    await body(tester, db);
    await tester.pumpWidget(const SizedBox.shrink());
    // Flutter (testing): widget tests run on a fake clock, and a timer only
    // fires when the test pumps a frame. Awaiting `close()` directly would
    // wait forever on drift's timers, so pump until it has finished.
    var closed = false;
    unawaited(db.close().whenComplete(() => closed = true));
    for (var i = 0; i < 20 && !closed; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(closed, isTrue, reason: 'the test database did not close');
    EditableText.debugDeterministicCursor = false;
  });
}
