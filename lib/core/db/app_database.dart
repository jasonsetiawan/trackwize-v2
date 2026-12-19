import 'package:drift/drift.dart';
import 'package:trackwize/core/db/enums.dart';
import 'package:trackwize/core/db/seed_data.dart';
import 'package:trackwize/core/db/tables.dart';

// Re-exported so code that uses the database gets the enums with one import.
export 'package:trackwize/core/db/enums.dart';

// Flutter: `part` pulls the generated file into this library, as if its code
// were written here (a bit like a C++ #include of a generated .inc file).
// Run `dart run build_runner build` to (re)create it after changing
// tables.dart. It is gitignored (see docs/decisions.md).
part 'app_database.g.dart';

/// The app's single SQLite database.
///
/// [executor] decides where the data lives: a file on the phone in the app,
/// or `NativeDatabase.memory()` in tests (D7).
@DriftDatabase(tables: [Accounts, Categories, Transactions, Transfers])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Bump this and add a step to [migration] whenever tables.dart changes.
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      // Flutter (drift): a batch sends many statements in one go, inside a
      // single SQL transaction.
      await batch((b) {
        b.insertAll(categories, defaultCategories);
        b.insertAll(accounts, defaultAccounts);
      });
    },
    beforeOpen: (details) async {
      // SQLite ignores foreign keys unless this is switched on for each
      // connection.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
