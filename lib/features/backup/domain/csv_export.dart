import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/backup/domain/backup.dart';

/// The CSV file's columns, in order.
const csvHeader = [
  'Date',
  'Type',
  'Amount',
  'Category',
  'Account',
  'To account',
  'Fee',
  'Note',
  'Source',
];

/// One line of the CSV: an entry or a transfer, already as text.
typedef CsvRow = List<String>;

/// The entries and transfers of [month] (or of all time, if null), oldest
/// first, one row each in [csvHeader]'s columns.
///
/// [data] is everything in the database (a [Backup] read from it), so names
/// can be looked up for archived accounts and categories too.
///
/// A transfer's fee is stored as an expense in Fees (D16), but it shows
/// once, in the transfer's Fee column, not again as an expense of its own:
/// the CSV lists what the owner entered. Amounts are plain whole rupiah
/// (`15000`), so a spreadsheet can add them up (D3).
List<CsvRow> csvRows(Backup data, {Month? month}) {
  final accounts = {for (final a in data.accounts) a.id: a.name};
  final categories = {for (final c in data.categories) c.id: c.name};
  final fees = {for (final t in data.transfers) ?t.feeTransactionId};
  bool inRange(DateTime d) => month == null || month.contains(d);

  // Flutter (Dart): a record `(DateTime, int, CsvRow)` is a small anonymous
  // tuple, like Python's (a, b, c): here the date and a tiebreak to sort by,
  // and the row.
  final rows = <(DateTime, int, CsvRow)>[
    for (final t in data.transactions)
      if (!fees.contains(t.id) && inRange(t.occurredAt))
        (
          t.occurredAt,
          t.id,
          [
            formatCsvDate(t.occurredAt),
            t.kind.name,
            '${t.amount}',
            categories[t.categoryId] ?? '',
            accounts[t.accountId] ?? '',
            '',
            '',
            t.note ?? '',
            t.source.name,
          ],
        ),
    for (final t in data.transfers)
      if (inRange(t.occurredAt))
        (
          t.occurredAt,
          t.id,
          [
            formatCsvDate(t.occurredAt),
            'transfer',
            '${t.amount}',
            '',
            accounts[t.fromAccountId] ?? '',
            accounts[t.toAccountId] ?? '',
            t.fee > 0 ? '${t.fee}' : '',
            t.note ?? '',
            // Transfers have no source column: they are always typed in.
            TransactionSource.manual.name,
          ],
        ),
  ];
  // Oldest first; at the same moment, by id, so the order never varies
  // (Dart's sort isn't stable, so the tiebreak is spelled out).
  rows.sort((a, b) {
    final byDate = a.$1.compareTo(b.$1);
    return byDate != 0 ? byDate : a.$2.compareTo(b.$2);
  });
  return [for (final (_, _, row) in rows) row];
}

/// The CSV file's text for [rows], with [csvHeader] first.
///
/// It follows RFC 4180: lines end with CRLF, and a field is quoted when it
/// holds a comma, a quote or a line break, with quotes inside doubled. It
/// starts with a UTF-8 byte order mark, which Excel needs to read names
/// like "Café" correctly; Google Sheets ignores it.
String encodeCsv(List<CsvRow> rows) {
  final buffer = StringBuffer('\uFEFF');
  for (final row in [csvHeader, ...rows]) {
    buffer
      ..writeAll(row.map(_field), ',')
      ..write('\r\n');
  }
  return buffer.toString();
}

String _field(String value) {
  if (!value.contains(RegExp(r'[",\r\n]'))) return value;
  return '"${value.replaceAll('"', '""')}"';
}

/// `2026-12-26 14:30`, in local time: sorts as text and spreadsheets read
/// it as a date.
String formatCsvDate(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)} '
      '${two(d.hour)}:${two(d.minute)}';
}

/// The file name the save dialog suggests: `trackwize-2026-12.csv` for a
/// month, `trackwize-all-2026-12-26.csv` for everything (dated [today]).
String csvFileName({Month? month, required DateTime today}) => month == null
    ? 'trackwize-all-${formatCsvDate(today).substring(0, 10)}.csv'
    : 'trackwize-$month.csv';

/// The file name the save dialog suggests for a backup made on [today]:
/// `trackwize-backup-2026-12-26.json`.
String backupFileName(DateTime today) =>
    'trackwize-backup-${formatCsvDate(today).substring(0, 10)}.json';
