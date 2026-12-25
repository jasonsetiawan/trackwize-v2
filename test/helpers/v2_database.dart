import 'package:drift/native.dart';
import 'package:trackwize/core/db/app_database.dart';

import '../core/db/schemas.dart';

/// An in-memory database that looks exactly like a v2 file on a phone (M3
/// to M5a): the v2 tables, Cash and BCA, two categories, one expense, and
/// `user_version = 2`. Opening it with [AppDatabase] makes drift run
/// `onUpgrade(from: 2, to: 3)`.
AppDatabase openV2Database() => AppDatabase(
  NativeDatabase.memory(
    setup: (raw) {
      for (final sql in schemaV2) {
        raw.execute(sql);
      }
      raw.execute('''
INSERT INTO accounts (id, name, type, opening_balance, icon_key, color_value)
VALUES
  (1, 'Cash', 'cash', 50000, 'account_balance_wallet', 4281236786),
  (2, 'BCA', 'bank', 0, 'account_balance', 4279592384)''');
      raw.execute('''
INSERT INTO categories (id, name, kind, icon_key, color_value, system_key)
VALUES
  (1, 'Snacks', 'expense', 'cookie', 4294948685, NULL),
  (2, 'Fees', 'expense', 'account_balance', 4287669422, 'fees')''');
      raw.execute('''
INSERT INTO transactions (amount, kind, account_id, category_id, occurred_at)
VALUES (15000, 'expense', 1, 1, 1797000000)''');
      raw.userVersion = 2;
    },
  ),
);
