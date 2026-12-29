import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/app.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/settings/app_preferences.dart';
import 'package:trackwize/features/backup/data/backup_repository.dart';
import 'package:trackwize/features/backup/data/file_store.dart';
import 'package:trackwize/features/backup/data/safety_copy.dart';
import 'package:trackwize/features/backup/domain/backup.dart';
import 'package:trackwize/features/backup/presentation/backup_screen.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';

import '../../../helpers/sample_data.dart';
import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

/// The save and open dialogs, played by the test.
class FakeFileStore implements FileStore {
  /// What was saved, by name.
  final saved = <String, Uint8List>{};

  /// The file the next open "picks"; null is a cancel.
  OpenedFile? toOpen;

  /// The save dialog is cancelled.
  bool cancelSave = false;

  @override
  Future<String?> save({
    required String suggestedName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    if (cancelSave) return null;
    saved[suggestedName] = bytes;
    return suggestedName;
  }

  @override
  Future<OpenedFile?> open() async => toOpen;
}

/// The safety copy, kept in memory instead of a file: the file side has its
/// own tests (`safety_copy_test.dart`), and widget tests run on a fake clock
/// that real file I/O doesn't follow.
class MemorySafetyCopyStore implements SafetyCopyStore {
  SafetyCopy? kept;
  SafetyCopy? _staged;

  @override
  Future<SafetyCopy?> load({required int currentSchema}) async => kept;

  @override
  Future<void> stage(SafetyCopy copy) async => _staged = copy;

  @override
  Future<void> commit() async => kept = _staged;

  @override
  Future<void> discard() async => _staged = null;

  @override
  Future<void> clear() async => kept = null;
}

OpenedFile _file(String text, {String name = 'trackwize-backup.json'}) =>
    OpenedFile(name: name, bytes: utf8.encode(text));

void main() {
  // A test reads the database through a second BackupRepository while the
  // app holds it: the same database, so drift's warning doesn't apply.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late FakeFileStore files;
  late MemorySafetyCopyStore copies;
  late Map<String, String> prefs;

  setUp(() {
    files = FakeFileStore();
    copies = MemorySafetyCopyStore();
    prefs = {};
  });

  Future<void> openBackup(WidgetTester tester, AppDatabase db) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(412, 1400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...testOverrides(db, prefs: AppPreferences.memory(prefs)),
          fileStoreProvider.overrideWithValue(files),
          safetyCopyStoreProvider.overrideWithValue(copies),
        ],
        child: const TrackwizeApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tab-Portfolio')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-backup')));
    await tester.pumpAndSettle();
  }

  Future<void> back(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
  }

  Future<int> entryCount(AppDatabase db) async =>
      (await BackupRepository(db).read(now: testNow)).counts.entries;

  testWidgetsWithDb('backing up saves everything and says when', (
    tester,
    db,
  ) async {
    await fillSampleData(db);
    await openBackup(tester, db);
    expect(find.text('Not backed up yet'), findsOneWidget);
    expect(find.text('Your data is only on this phone.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('back-up-now')));
    await tester.pumpAndSettle();

    final bytes = files.saved['trackwize-backup-2026-12-20.json']!;
    final backup = Backup.decode(utf8.decode(bytes), currentSchema: 3);
    expect(backup.counts.entries, 5);
    expect(backup.counts.transfers, 2);
    expect(find.text('Backed up just now'), findsOneWidget);
    expect(find.text('20 Dec 2026, 09:00'), findsOneWidget);
    expect(find.text('trackwize-backup-2026-12-20.json'), findsOneWidget);
    expect(prefs['last_backup_file'], 'trackwize-backup-2026-12-20.json');

    // Settings follows at once.
    await back(tester);
    expect(find.text('Last backup today'), findsOneWidget);
  });

  testWidgetsWithDb('a cancelled save changes nothing', (tester, db) async {
    files.cancelSave = true;
    await openBackup(tester, db);
    await tester.tap(find.byKey(const ValueKey('back-up-now')));
    await tester.pumpAndSettle();
    expect(find.text('Not backed up yet'), findsOneWidget);
    expect(prefs, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgetsWithDb('an earlier backup shows its date and how long ago', (
    tester,
    db,
  ) async {
    await AppPreferences.memory(prefs).setLastBackup(
      LastBackup(
        at: DateTime(2026, 12, 18, 21, 10),
        fileName: 'trackwize-backup-2026-12-18.json',
      ),
    );
    await openBackup(tester, db);
    expect(find.text('Last backup'), findsOneWidget);
    expect(find.text('18 Dec 2026, 21:10'), findsOneWidget);
    expect(
      find.text('2 days ago · trackwize-backup-2026-12-18.json'),
      findsOneWidget,
    );
    await back(tester);
    expect(find.text('Last backup 2 days ago'), findsOneWidget);
  });

  testWidgetsWithDb('restore asks first, replaces everything, and undoes', (
    tester,
    db,
  ) async {
    await fillSampleData(db);
    // The backup: the sample data as it is now.
    final file = (await BackupRepository(db).read(now: testNow)).encode();
    // Then one more entry on the phone, which the restore will remove.
    await TransactionRepository(db).add(
      amount: 15000,
      accountId: await cashAccountId(db),
      categoryId: await categoryId(db, 'Food & Drinks'),
      occurredAt: DateTime(2026, 12, 20, 8),
    );
    expect(await entryCount(db), 6);

    files.toOpen = _file(file);
    await openBackup(tester, db);
    expect(find.text('Undo restore'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('restore')));
    await tester.pumpAndSettle();

    expect(find.text('Restore this backup?'), findsOneWidget);
    expect(
      find.text('trackwize-backup.json, made on 20 Dec 2026 at 09:00.'),
      findsOneWidget,
    );
    expect(
      find.text('Everything on this phone is replaced by the backup.'),
      findsOneWidget,
    );
    // Entries: 5 in the backup, 6 on the phone.
    expect(find.text('Backup'), findsWidgets);
    expect(find.text('This phone'), findsOneWidget);
    final table = tester.widget<CountsTable>(find.byType(CountsTable));
    expect((table.a.entries, table.b.entries), (5, 6));
    expect(find.text('6'), findsOneWidget);

    await tester.tap(find.text('Replace with backup'));
    await tester.pumpAndSettle();
    expect(await entryCount(db), 5);
    expect(copies.kept, isNotNull);
    expect(find.text('Restored today, 09:00'), findsOneWidget);
    expect(
      find.text(
        'From the backup of 20 Dec 2026. What was on the phone before is '
        'kept, so you can undo.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('undo-restore')));
    await tester.pumpAndSettle();
    expect(find.text('Undo the restore?'), findsOneWidget);
    expect(
      find.text(
        'This puts back what was on the phone before the restore today at '
        '09:00.',
      ),
      findsOneWidget,
    );
    expect(find.text('Before'), findsOneWidget);
    expect(
      find.text('Back up first if you want to keep them.'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Undo restore').last);
    await tester.pumpAndSettle();
    expect(await entryCount(db), 6);
    expect(copies.kept, isNull);
    expect(find.text('Undo restore'), findsNothing);
  });

  testWidgetsWithDb('cancelling the restore sheet changes nothing', (
    tester,
    db,
  ) async {
    files.toOpen = _file(
      (await BackupRepository(db).read(now: testNow)).encode(),
    );
    await fillSampleData(db);
    await openBackup(tester, db);
    await tester.tap(find.byKey(const ValueKey('restore')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await entryCount(db), 5);
    expect(copies.kept, isNull);
    expect(find.text('Undo restore'), findsNothing);
  });

  testWidgetsWithDb('a backup from a newer app is refused', (tester, db) async {
    final json = (await BackupRepository(db).read(now: testNow)).toJson()
      ..['schemaVersion'] = 99
      ..['appVersion'] = '2.4.0';
    files.toOpen = _file(jsonEncode(json));
    await openBackup(tester, db);
    await tester.tap(find.byKey(const ValueKey('restore')));
    await tester.pumpAndSettle();
    expect(find.text('Restore this backup?'), findsNothing);
    expect(
      find.text(
        'Can’t restore: this backup is from a newer version of Trackwize. '
        'Update the app, then try again.',
      ),
      findsOneWidget,
    );
  });

  testWidgetsWithDb('a file that isn’t a backup is refused', (
    tester,
    db,
  ) async {
    await openBackup(tester, db);
    for (final file in [
      _file('{"hello": "world"}', name: 'notes.json'),
      OpenedFile(name: 'photo.jpg', bytes: Uint8List.fromList([0xFF, 0xD8])),
    ]) {
      files.toOpen = file;
      await tester.tap(find.byKey(const ValueKey('restore')));
      await tester.pumpAndSettle();
      expect(find.text('Restore this backup?'), findsNothing);
      expect(
        find.text(
          'Can’t restore: this file isn’t a Trackwize backup, or it’s '
          'damaged. Nothing was changed.',
        ),
        findsOneWidget,
      );
    }
  });

  testWidgetsWithDb('exports the month on Transactions, or everything', (
    tester,
    db,
  ) async {
    await fillSampleData(db);
    await openBackup(tester, db);
    // December: 4 entries and 2 transfers. All time adds the November one.
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('6 entries and transfers · CSV'), findsOneWidget);
    expect(
      find.text('7 entries and transfers since Nov 2026 · CSV'),
      findsOneWidget,
    );
    expect(
      find.text('The month follows the one shown on Transactions.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('export-month')));
    await tester.pumpAndSettle();
    final bytes = files.saved['trackwize-2026-12.csv']!;
    // The UTF-8 byte order mark, which `utf8.decode` drops when reading.
    expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
    final csv = utf8.decode(bytes);
    expect(csv, startsWith('Date,Type,Amount'));
    // The header, then six rows, each ending in CRLF.
    expect('\r\n'.allMatches(csv).length, greaterThanOrEqualTo(7));
    expect(find.text('Saved as trackwize-2026-12.csv'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('export-all')));
    await tester.pumpAndSettle();
    expect(files.saved, contains('trackwize-all-2026-12-20.csv'));
    expect(find.text('Saved as trackwize-all-2026-12-20.csv'), findsOneWidget);
  });

  testWidgetsWithDb('nothing to export: the rows are greyed out', (
    tester,
    db,
  ) async {
    await openBackup(tester, db);
    expect(find.text('0 entries and transfers · CSV'), findsNWidgets(2));
    await tester.tap(find.byKey(const ValueKey('export-all')));
    await tester.pumpAndSettle();
    expect(files.saved, isEmpty);
  });
}
