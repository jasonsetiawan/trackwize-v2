import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/settings/app_preferences.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/backup/data/backup_repository.dart';
import 'package:trackwize/features/backup/domain/backup_status.dart';

import '../../../helpers/sample_data.dart';
import '../../../helpers/test_database.dart';

void main() {
  final today = DateTime(2026, 12, 26, 14, 40);

  test('the Settings row says how long ago the last backup was', () {
    expect(lastBackupSummary(null, today: today), 'Not backed up yet');
    expect(
      lastBackupSummary(
        LastBackup(at: DateTime(2026, 12, 24, 21, 10), fileName: 'b.json'),
        today: today,
      ),
      'Last backup 2 days ago',
    );
    expect(
      lastBackupSummary(
        LastBackup(at: DateTime(2026, 12, 26, 8), fileName: 'b.json'),
        today: today,
      ),
      'Last backup today',
    );
  });

  test('counts group thousands with dots, and one is singular', () {
    expect(formatCount(1294), '1.294');
    expect(entriesAndTransfers(1), '1 entry or transfer');
    expect(entriesAndTransfers(0), '0 entries and transfers');
    expect(entriesAndTransfers(1294), '1.294 entries and transfers');
  });

  test('the undo warning names what is lost', () {
    expect(undoLossWarning(0), 'Changes made since the restore will be lost.');
    expect(
      undoLossWarning(1),
      '1 entry or transfer added since the restore will be lost.',
    );
    expect(
      undoLossWarning(3),
      '3 entries and transfers added since the restore will be lost.',
    );
  });

  test('restored label: today, yesterday, else the date', () {
    expect(
      restoredLabel(DateTime(2026, 12, 26, 14, 32), today: today),
      'Restored today, 14:32',
    );
    expect(
      restoredLabel(DateTime(2026, 12, 25, 9, 5), today: today),
      'Restored yesterday, 09:05',
    );
    expect(
      restoredLabel(DateTime(2026, 12, 20, 14, 32), today: today),
      'Restored 20 Dec, 14:32',
    );
  });

  test('the first month is the oldest entry or transfer', () async {
    final db = openTestDatabase();
    addTearDown(db.close);
    final repository = BackupRepository(db);
    expect(firstMonth(await repository.read(now: today)), isNull);

    await fillSampleData(db);
    // The Hobbies entry on 14 Nov is the oldest.
    expect(firstMonth(await repository.read(now: today)), Month(2026, 11));
  });
}
