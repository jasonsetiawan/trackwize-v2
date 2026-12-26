import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/features/backup/domain/backup.dart';

const _schema = 3;

DateTime _at(int day, [int hour = 9]) => DateTime(2026, 12, day, hour);

/// A small backup with one of each row, nullable fields both set and unset.
Backup _sample() => Backup(
  createdAt: _at(26, 14),
  appVersion: '2.0.0',
  schemaVersion: _schema,
  accounts: [
    Account(
      id: 1,
      name: 'Cash',
      type: AccountType.cash,
      openingBalance: 100000,
      sortOrder: 0,
      isArchived: false,
      createdAt: _at(1),
      iconKey: 'account_balance_wallet',
      colorValue: 0xFF2E7D32,
    ),
    Account(
      id: 2,
      name: 'Visa',
      type: AccountType.credit,
      openingBalance: -50000,
      sortOrder: 1,
      isArchived: true,
      createdAt: _at(2),
      iconKey: 'credit_card',
      colorValue: 0xFFEF6C00,
    ),
  ],
  categories: [
    Category(
      id: 7,
      name: 'Food & Drinks',
      kind: CategoryKind.expense,
      iconKey: 'restaurant',
      colorValue: 0xFFE57373,
      sortOrder: 0,
      isArchived: false,
      createdAt: _at(1),
    ),
    Category(
      id: 8,
      name: 'Fees',
      kind: CategoryKind.expense,
      iconKey: 'account_balance',
      colorValue: 0xFF90A4AE,
      sortOrder: 1,
      isArchived: false,
      systemKey: CategorySystemKey.fees,
      createdAt: _at(1),
    ),
  ],
  transactions: [
    Transaction(
      id: 10,
      amount: 25000,
      kind: CategoryKind.expense,
      accountId: 1,
      categoryId: 7,
      occurredAt: _at(26, 12),
      note: 'Lunch, "extra" 🌶️',
      source: TransactionSource.ocr,
      rawPayload: 'TOTAL 25.000',
      createdAt: _at(26, 12),
      updatedAt: _at(26, 13),
    ),
    Transaction(
      id: 11,
      amount: 2500,
      kind: CategoryKind.expense,
      accountId: 1,
      categoryId: 8,
      occurredAt: _at(25),
      source: TransactionSource.manual,
      createdAt: _at(25),
      updatedAt: _at(25),
    ),
  ],
  transfers: [
    Transfer(
      id: 3,
      amount: 40000,
      fee: 2500,
      fromAccountId: 1,
      toAccountId: 2,
      feeTransactionId: 11,
      occurredAt: _at(25),
      createdAt: _at(25),
      updatedAt: _at(25),
    ),
  ],
  budgets: [
    Budget(
      id: 1,
      categoryId: 7,
      fromMonth: 202611,
      amount: 600000,
      createdAt: _at(1),
    ),
    Budget(id: 2, categoryId: 7, fromMonth: 202612, createdAt: _at(2)),
  ],
);

Backup _decode(Map<String, Object?> json) =>
    Backup.decode(jsonEncode(json), currentSchema: _schema);

/// [_sample]'s JSON after [change], decoded.
Backup _decodeChanged(void Function(Map<String, dynamic> json) change) {
  // A JSON round trip gives plain, mutable maps and lists to edit.
  final json = jsonDecode(_sample().encode()) as Map<String, dynamic>;
  change(json);
  return _decode(json);
}

Map<String, dynamic> _row(Map<String, dynamic> json, String table, int i) =>
    (json[table] as List)[i] as Map<String, dynamic>;

void main() {
  test('encode then decode gives back every row and field', () {
    final original = _sample();
    final back = Backup.decode(original.encode(), currentSchema: _schema);

    expect(back.createdAt, original.createdAt);
    expect(back.appVersion, '2.0.0');
    expect(back.schemaVersion, _schema);
    // Flutter (drift): generated row classes compare by value (==), like a
    // Rust struct with #[derive(PartialEq)].
    expect(back.accounts, original.accounts);
    expect(back.categories, original.categories);
    expect(back.transactions, original.transactions);
    expect(back.transfers, original.transfers);
    expect(back.budgets, original.budgets);
  });

  test('the file names its format and versions, and stores dates as '
      'Unix seconds', () {
    final json = jsonDecode(_sample().encode()) as Map<String, dynamic>;
    expect(json['format'], 'trackwize-backup');
    expect(json['formatVersion'], 1);
    expect(json['schemaVersion'], _schema);
    expect(json['createdAt'], _at(26, 14).millisecondsSinceEpoch ~/ 1000);
    expect(_row(json, 'accounts', 0)['type'], 'cash');
  });

  test('counts leave out transfer fees from the entries', () {
    expect(
      _sample().counts,
      const BackupCounts(
        accounts: 2,
        categories: 2,
        entries: 1,
        transfers: 1,
        budgets: 2,
      ),
    );
  });

  group('refuses a file that is not a backup', () {
    for (final (what, text) in [
      ('not JSON', 'hello'),
      ('a JSON list', '[1, 2]'),
      ('another JSON object', '{"name": "Cash"}'),
      ('the wrong format name', '{"format": "other-app-backup"}'),
    ]) {
      test(what, () {
        expect(
          () => Backup.decode(text, currentSchema: _schema),
          throwsA(isA<NotABackupException>()),
        );
      });
    }
  });

  test('refuses a backup from a newer schema or format', () {
    expect(
      () => _decodeChanged((j) => j['schemaVersion'] = _schema + 1),
      throwsA(isA<BackupTooNewException>()),
    );
    expect(
      () => _decodeChanged((j) => j['formatVersion'] = 2),
      throwsA(isA<BackupTooNewException>()),
    );
  });

  // Flutter (test): `having` checks one property of the thrown object, so
  // the test says which field the message must name.
  Matcher damaged(String detail) => throwsA(
    isA<DamagedBackupException>().having(
      (e) => e.detail,
      'detail',
      contains(detail),
    ),
  );

  test('names a missing or mistyped field', () {
    expect(
      () => _decodeChanged((j) => _row(j, 'accounts', 1).remove('name')),
      damaged('accounts[1].name'),
    );
    expect(
      () => _decodeChanged((j) => _row(j, 'transactions', 0)['amount'] = '1'),
      damaged('transactions[0].amount'),
    );
    expect(
      () => _decodeChanged((j) => _row(j, 'accounts', 0)['type'] = 'stocks'),
      damaged('accounts[0].type'),
    );
    expect(
      () => _decodeChanged((j) => j.remove('budgets')),
      damaged('budgets'),
    );
    expect(
      () => _decodeChanged((j) => j.remove('createdAt')),
      damaged('header'),
    );
  });

  test('refuses an id that points at a missing row', () {
    expect(
      () => _decodeChanged((j) => _row(j, 'transfers', 0)['toAccountId'] = 99),
      damaged('transfer 3'),
    );
    expect(
      () => _decodeChanged(
        (j) => _row(j, 'transfers', 0)['feeTransactionId'] = 12,
      ),
      damaged('transfer 3'),
    );
    expect(
      () => _decodeChanged((j) => _row(j, 'budgets', 0)['categoryId'] = 99),
      damaged('budget 1'),
    );
  });

  test('refuses an id used twice, and a backup without Fees', () {
    expect(
      () => _decodeChanged((j) => _row(j, 'accounts', 1)['id'] = 1),
      damaged('accounts has id 1 twice'),
    );
    expect(
      () => _decodeChanged((j) => _row(j, 'categories', 1)['systemKey'] = null),
      damaged('Fees'),
    );
  });
}
