import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/backup/data/backup_repository.dart';
import 'package:trackwize/features/backup/domain/backup.dart';
import 'package:trackwize/features/backup/domain/csv_export.dart';

import '../../../helpers/sample_data.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late Backup data;

  setUp(() async {
    db = openTestDatabase();
    await fillSampleData(db);
    data = await BackupRepository(db).read(now: DateTime(2026, 12, 26));
  });
  tearDown(() => db.close());

  test('a month lists its entries and transfers, oldest first', () {
    final rows = csvRows(data, month: Month(2026, 12));
    expect(rows.map((r) => r.take(3).join(' ')), [
      '2026-12-01 08:00 income 8500000',
      '2026-12-03 10:00 transfer 100000',
      '2026-12-12 20:30 expense 300000',
      '2026-12-20 18:45 expense 87500',
      '2026-12-25 09:00 transfer 500000',
      '2026-12-26 12:10 expense 25000',
    ]);
  });

  test('everything includes other months and archived categories', () {
    final rows = csvRows(data);
    expect(rows, hasLength(7));
    expect(rows.first, [
      '2026-11-14 16:00',
      'expense',
      '120000',
      'Hobbies',
      'Cash',
      '',
      '',
      '',
      'manual',
    ]);
  });

  test('a transfer names both accounts and carries its fee, which is not '
      'listed again as an expense', () {
    final rows = csvRows(data, month: Month(2026, 12));
    expect(rows.where((r) => r[3] == 'Fees'), isEmpty);
    expect(rows.firstWhere((r) => r[0] == '2026-12-25 09:00'), [
      '2026-12-25 09:00',
      'transfer',
      '500000',
      '',
      'BCA',
      'GoPay',
      '2500',
      'Top up',
      'manual',
    ]);
    // Without a fee, the Fee column stays empty.
    expect(rows.firstWhere((r) => r[0] == '2026-12-03 10:00')[6], '');
  });

  test('an entry keeps its category, account, note and source', () {
    final rows = csvRows(data, month: Month(2026, 12));
    expect(rows.firstWhere((r) => r[2] == '87500'), [
      '2026-12-20 18:45',
      'expense',
      '87500',
      'Groceries',
      'BCA',
      '',
      '',
      '',
      'ocr',
    ]);
  });

  test('an empty month has no rows, and its file only the header', () {
    final rows = csvRows(data, month: Month(2026, 6));
    expect(rows, isEmpty);
    expect(encodeCsv(rows), '\uFEFF${csvHeader.join(',')}\r\n');
  });

  test('the file starts with a byte order mark, ends lines with CRLF and '
      'quotes fields that need it', () {
    final text = encodeCsv([
      ['plain', 'a, b', 'say "hi"', trickyNote],
    ]);
    expect(
      text,
      '\uFEFF${csvHeader.join(',')}\r\n'
      'plain,"a, b","say ""hi""","Lunch, with ""extra"" sambal\nand 🌶️"\r\n',
    );
  });

  test('file names', () {
    final today = DateTime(2026, 12, 26, 14, 30);
    expect(
      csvFileName(month: Month(2026, 12), today: today),
      'trackwize-2026-12.csv',
    );
    expect(csvFileName(today: today), 'trackwize-all-2026-12-26.csv');
    expect(backupFileName(today), 'trackwize-backup-2026-12-26.json');
  });
}
