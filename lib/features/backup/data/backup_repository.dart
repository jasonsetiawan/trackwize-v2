import 'package:drift/drift.dart';
import 'package:drift/native.dart' show SqliteException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/app_info.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/db/database_provider.dart';
import 'package:trackwize/features/backup/domain/backup.dart';

final backupRepositoryProvider = Provider<BackupRepository>(
  (ref) => BackupRepository(ref.watch(appDatabaseProvider)),
);

/// Reads the whole database into a [Backup], and replaces the whole
/// database with one.
class BackupRepository {
  BackupRepository(this._db);

  final AppDatabase _db;

  /// The schema a backup must follow to be restored here.
  int get schemaVersion => _db.schemaVersion;

  /// Every row of every table, stamped [now].
  ///
  /// The reads share one SQL transaction, so the backup is a consistent
  /// snapshot even if something writes while it runs.
  Future<Backup> read({required DateTime now}) => _db.transaction(
    () async => Backup(
      createdAt: now,
      appVersion: appVersion,
      schemaVersion: _db.schemaVersion,
      // Flutter (drift): `select(table).get()` is `SELECT * FROM table`,
      // returning the generated row classes. Ordered by id so two backups
      // of the same data are the same file.
      accounts: await _all(_db.accounts),
      categories: await _all(_db.categories),
      transactions: await _all(_db.transactions),
      transfers: await _all(_db.transfers),
      budgets: await _all(_db.budgets),
    ),
  );

  // Flutter (drift): `TableInfo<T, R>` is "a table whose rows are R", so
  // this one generic helper reads any of the five tables. They all have an
  // `id` column, but the generic type can't say so, so the ORDER BY names
  // it as a bit of SQL (`CustomExpression`).
  Future<List<R>> _all<T extends Table, R>(TableInfo<T, R> table) =>
      (_db.select(table)..orderBy([
            (t) => OrderingTerm(expression: const CustomExpression<int>('id')),
          ]))
          .get();

  /// Deletes every row and inserts [backup]'s, ids included, in one SQL
  /// transaction: if anything fails, nothing changes.
  ///
  /// [backup] was checked when it was read ([Backup.decode]), so a failure
  /// here means the database refused a row (two accounts with one name, say).
  /// That is reported as a [DamagedBackupException]. Balances are not
  /// checked against the M5a rule (D31): an account the backup has below
  /// Rp 0 was already like that on the phone it came from (a delete may
  /// leave one there), and a restore must bring back exactly what was saved.
  Future<void> replaceWith(Backup backup) async {
    if (backup.schemaVersion != _db.schemaVersion) {
      throw ArgumentError.value(
        backup.schemaVersion,
        'backup.schemaVersion',
        'must be ${_db.schemaVersion}; Backup.decode upgrades older ones',
      );
    }
    try {
      await _db.transaction(() async {
        // Children before parents, so no foreign key ever points at a row
        // that has gone: a transfer points at its fee transaction, budgets
        // and transactions at categories, everything at accounts.
        await _db.delete(_db.transfers).go();
        await _db.delete(_db.budgets).go();
        await _db.delete(_db.transactions).go();
        await _db.delete(_db.categories).go();
        await _db.delete(_db.accounts).go();
        // Parents first on the way back in. Each generated row class is an
        // `Insertable`, so its id goes in as it is. SQLite then continues
        // new ids after the highest one inserted.
        await _db.batch((b) {
          b.insertAll(_db.accounts, backup.accounts);
          b.insertAll(_db.categories, backup.categories);
          b.insertAll(_db.transactions, backup.transactions);
          b.insertAll(_db.transfers, backup.transfers);
          b.insertAll(_db.budgets, backup.budgets);
        });
      });
    } on SqliteException catch (e) {
      throw DamagedBackupException('the database refused a row: ${e.message}');
    }
  }

  /// How many entries and transfers were added after [time]: what an undo
  /// would lose (restored rows keep their own, earlier, creation times).
  Future<int> addedSince(DateTime time) async {
    final row = await _db
        .customSelect(
          'SELECT (SELECT COUNT(*) FROM transactions t WHERE t.created_at > ?1 '
          'AND t.id NOT IN (SELECT fee_transaction_id FROM transfers '
          'WHERE fee_transaction_id IS NOT NULL)) '
          '+ (SELECT COUNT(*) FROM transfers WHERE created_at > ?1) AS n',
          variables: [Variable.withDateTime(time)],
        )
        .getSingle();
    return row.read<int>('n');
  }
}
