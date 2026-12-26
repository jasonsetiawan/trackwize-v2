import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/features/backup/data/backup_repository.dart';
import 'package:trackwize/features/backup/data/safety_copy.dart';
import 'package:trackwize/features/backup/domain/backup.dart';

import '../../../helpers/sample_data.dart';
import '../../../helpers/test_database.dart';

final _restoredAt = DateTime(2026, 12, 26, 14, 32);

void main() {
  // Two databases at once is the point here (one phone backs up, another
  // restores), so drift's warning about a second database is off.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory folder;
  late AppDatabase phone;
  late BackupRepository repository;
  late Restorer restorer;

  /// A backup holding only a fresh install's seeded rows.
  late Backup freshBackup;

  setUp(() async {
    // Flutter (Dart): a real temporary folder stands in for the app's
    // private storage, so the file code runs as it does on the phone.
    folder = await Directory.systemTemp.createTemp('trackwize_test_');
    phone = openTestDatabase();
    await fillSampleData(phone);
    repository = BackupRepository(phone);
    restorer = Restorer(
      repository,
      SafetyCopyStore(() async => folder),
      () => _restoredAt,
    );

    final fresh = openTestDatabase(openingBalance: 0);
    freshBackup = await BackupRepository(
      fresh,
    ).read(now: DateTime(2026, 12, 24, 21, 10));
    await fresh.close();
  });
  tearDown(() async {
    await phone.close();
    await folder.delete(recursive: true);
  });

  Future<String> snapshot() async =>
      (await repository.read(now: _restoredAt)).encode();

  test('there is no copy before the first restore', () async {
    expect(await restorer.safetyCopy(), isNull);
    expect(await restorer.undo(), isFalse);
  });

  test('a restore keeps what was there, and undo brings it back', () async {
    final before = await snapshot();

    await restorer.restore(freshBackup);
    expect(await phone.select(phone.transfers).get(), isEmpty);

    final copy = await restorer.safetyCopy();
    expect(copy, isNotNull);
    expect(copy!.restoredAt, _restoredAt);
    expect(copy.restoredBackupMadeAt, DateTime(2026, 12, 24, 21, 10));
    expect(copy.before.counts.transfers, 2);

    expect(await restorer.undo(), isTrue);
    expect(await snapshot(), before);
    // One undo per restore.
    expect(await restorer.safetyCopy(), isNull);
    expect(await restorer.undo(), isFalse);
  });

  test('a second restore replaces the copy with the data before it', () async {
    await restorer.restore(freshBackup);
    final afterFirst = await snapshot();
    await restorer.restore(freshBackup);

    await restorer.undo();
    expect(await snapshot(), afterFirst);
  });

  test('a failed restore changes neither the data nor the copy', () async {
    await restorer.restore(freshBackup);
    final afterFirst = await snapshot();
    final copyBefore = (await restorer.safetyCopy())!.before.encode();

    final first = freshBackup.accounts.first;
    final broken = Backup(
      createdAt: freshBackup.createdAt,
      appVersion: freshBackup.appVersion,
      schemaVersion: freshBackup.schemaVersion,
      accounts: [...freshBackup.accounts, first.copyWith(id: 999)],
      categories: freshBackup.categories,
      transactions: freshBackup.transactions,
      transfers: freshBackup.transfers,
      budgets: freshBackup.budgets,
    );
    await expectLater(
      restorer.restore(broken),
      throwsA(isA<DamagedBackupException>()),
    );

    expect(await snapshot(), afterFirst);
    expect((await restorer.safetyCopy())!.before.encode(), copyBefore);
    expect(folder.listSync(), hasLength(1), reason: 'no staged file left');
  });

  test('a damaged copy counts as none', () async {
    await File('${folder.path}/restore-undo.json').writeAsString('{"oops"');
    expect(await restorer.safetyCopy(), isNull);
  });
}
