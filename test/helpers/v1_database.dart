import 'package:drift/native.dart';
import 'package:trackwize/core/db/app_database.dart';

import '../core/db/schemas.dart';

/// An in-memory database that looks exactly like a v1 file on a phone:
/// the v1 tables, three accounts (Cash, Mandiri, GoPay), one category and
/// one transaction, and `user_version = 1`. Opening it with [AppDatabase]
/// makes drift run `onUpgrade(from: 1, to: 2)`.
///
/// Used by test/core/db/migration_test.dart and by the on-device check in
/// integration_test/.
AppDatabase openV1Database() {
  // Flutter (drift): `setup` gets the raw sqlite3 connection before drift
  // touches it, so these statements run first, outside drift's migrations.
  return AppDatabase(
    NativeDatabase.memory(
      setup: (raw) {
        for (final sql in schemaV1) {
          raw.execute(sql);
        }
        raw.execute('''
INSERT INTO accounts (id, name, type, opening_balance) VALUES
  (1, 'Cash', 'cash', 50000),
  (2, 'Mandiri', 'bank', 0),
  (3, 'GoPay', 'ewallet', 0)''');
        raw.execute('''
INSERT INTO categories (id, name, kind, icon_key, color_value)
VALUES (1, 'Snacks', 'expense', 'cookie', 4294948685)''');
        raw.execute('''
INSERT INTO transactions (amount, kind, account_id, category_id, occurred_at)
VALUES (15000, 'expense', 1, 1, 1797000000)''');
        raw.userVersion = 1;
      },
    ),
  );
}

/// Column name → (type, NOT NULL, default) for [table], to compare schemas.
Future<Map<String, String>> columns(AppDatabase db, String table) async {
  final rows = await db.customSelect('PRAGMA table_info($table)').get();
  return {
    for (final r in rows)
      r.read<String>('name'):
          '${r.read<String>('type')} notnull=${r.read<int>('notnull')} '
          'default=${r.readNullable<String>('dflt_value')}',
  };
}
