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
@DriftDatabase(tables: [Accounts, Categories, Transactions, Transfers, Budgets])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Bump this and add a step to [migration] whenever tables.dart changes.
  /// Then add that version's frozen SQL to test/core/db/schemas.dart and an
  /// upgrade test (see migration_test.dart).
  ///
  /// History:
  /// - 1: M2, the first schema.
  /// - 2: M3, accounts get `icon_key` and `color_value`.
  /// - 3: M5b, the `budgets` table.
  @override
  int get schemaVersion => 3;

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
    // Flutter (drift): runs instead of onCreate when the phone already has
    // an older database file. SQLite stores the file's version in
    // `PRAGMA user_version`; drift compares it with [schemaVersion]. Each
    // `if` upgrades one step, so a v1 file walks 1 → 2 → 3 … in order and
    // keeps all its rows. Never edit a released step: add a new one.
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(accounts, accounts.iconKey);
        await m.addColumn(accounts, accounts.colorValue);
        for (final type in AccountType.values) {
          await (update(
            accounts,
          )..where((a) => a.type.equalsValue(type))).write(
            AccountsCompanion(
              iconKey: Value(type.defaultIconKey),
              colorValue: Value(type.defaultColorValue),
            ),
          );
        }
      }
      if (from < 3) {
        // A new table: nothing to copy, every category starts with no
        // budget.
        await m.createTable(budgets);
      }
    },
    beforeOpen: (details) async {
      // SQLite ignores foreign keys unless this is switched on for each
      // connection.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
