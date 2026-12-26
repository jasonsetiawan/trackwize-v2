import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/features/accounts/data/balance_guard.dart';
import 'package:trackwize/features/backup/data/backup_repository.dart';
import 'package:trackwize/features/backup/domain/backup.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';

import '../../../helpers/sample_data.dart';
import '../../../helpers/test_database.dart';

final _now = DateTime(2026, 12, 26, 14, 30);

void main() {
  // Two databases at once is the point here (one phone backs up, another
  // restores), so drift's warning about a second database is off.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase source;
  late AppDatabase target;

  setUp(() async {
    source = openTestDatabase();
    await fillSampleData(source);
    // A fresh install: only the seeded rows, with empty accounts.
    target = openTestDatabase(openingBalance: 0);
  });
  tearDown(() async {
    await source.close();
    await target.close();
  });

  Future<Map<String, int>> balances(AppDatabase db) async => {
    for (final b in await selectBalances(db, includeArchived: true).get())
      b.account.name: b.balance,
  };

  test('a backup restored on another phone gives the same rows and '
      'balances', () async {
    final backup = await BackupRepository(source).read(now: _now);
    final file = backup.encode();

    await BackupRepository(
      target,
    ).replaceWith(Backup.decode(file, currentSchema: target.schemaVersion));

    final restored = await BackupRepository(target).read(now: _now);
    expect(restored.accounts, backup.accounts);
    expect(restored.categories, backup.categories);
    expect(restored.transactions, backup.transactions);
    expect(restored.transfers, backup.transfers);
    expect(restored.budgets, backup.budgets);
    expect(await balances(target), await balances(source));
    // The same data makes the same file.
    expect(restored.encode(), file);
  });

  test('the backup holds the sample data', () async {
    final backup = await BackupRepository(source).read(now: _now);
    expect(backup.createdAt, _now);
    expect(backup.schemaVersion, source.schemaVersion);
    expect(backup.accounts.where((a) => a.isArchived), hasLength(1));
    expect(backup.categories.where((c) => c.isArchived), hasLength(1));
    expect(backup.transactions.map((t) => t.note), contains(trickyNote));
    expect(backup.budgets.where((b) => b.amount == null), hasLength(1));
    // 6 transactions: 5 entries and the fee, which counts with its transfer.
    expect(backup.transactions, hasLength(6));
    expect(backup.counts.entries, 5);
    expect(backup.counts.transfers, 2);
  });

  test('replacing removes rows that are not in the backup', () async {
    final empty = await BackupRepository(target).read(now: _now);
    await BackupRepository(source).replaceWith(empty);

    expect(await source.select(source.transactions).get(), isEmpty);
    expect(await source.select(source.transfers).get(), isEmpty);
    expect(await source.select(source.budgets).get(), isEmpty);
    expect((await source.select(source.accounts).get()).map((a) => a.name), [
      'Cash',
      'BCA',
    ]);
  });

  test('new rows after a restore get ids after the restored ones', () async {
    final backup = await BackupRepository(source).read(now: _now);
    await BackupRepository(target).replaceWith(backup);
    final highest = backup.transactions
        .map((t) => t.id)
        .reduce((a, b) => a > b ? a : b);

    final id = await TransactionRepository(target).add(
      amount: 1000,
      accountId: backup.accounts.first.id,
      categoryId: backup.categories.first.id,
      occurredAt: _now,
    );
    expect(id, greaterThan(highest));
  });

  test('a row the database refuses rolls the whole restore back', () async {
    final good = await BackupRepository(source).read(now: _now);
    final before = await BackupRepository(target).read(now: _now);
    // Two accounts with one name: the backup's checks allow it, but the
    // database's unique constraint doesn't.
    final first = good.accounts.first;
    final clash = Backup(
      createdAt: good.createdAt,
      appVersion: good.appVersion,
      schemaVersion: good.schemaVersion,
      accounts: [
        ...good.accounts,
        first.copyWith(id: 999, name: first.name),
      ],
      categories: good.categories,
      transactions: good.transactions,
      transfers: good.transfers,
      budgets: good.budgets,
    );

    await expectLater(
      BackupRepository(target).replaceWith(clash),
      throwsA(isA<DamagedBackupException>()),
    );
    final after = await BackupRepository(target).read(now: _now);
    expect(after.encode(), before.encode());
  });

  test('a backup of another schema must be decoded first', () async {
    final backup = await BackupRepository(source).read(now: _now);
    final other = Backup(
      createdAt: backup.createdAt,
      appVersion: backup.appVersion,
      schemaVersion: backup.schemaVersion - 1,
      accounts: backup.accounts,
      categories: backup.categories,
      transactions: backup.transactions,
      transfers: backup.transfers,
      budgets: backup.budgets,
    );
    expect(
      () => BackupRepository(target).replaceWith(other),
      throwsArgumentError,
    );
  });

  test('addedSince counts entries and transfers created after a time, '
      'not fees', () async {
    final repo = BackupRepository(source);
    final past = DateTime.now().subtract(const Duration(days: 1));
    final future = DateTime.now().add(const Duration(days: 1));
    // The sample's 5 entries and 2 transfers were all just created.
    expect(await repo.addedSince(past), 7);
    expect(await repo.addedSince(future), 0);
  });
}
