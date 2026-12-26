import 'dart:convert';

import 'package:trackwize/core/db/app_database.dart';

/// Everything in the database at one moment: what a backup file holds (M6).
///
/// The file is JSON, written by hand here rather than by drift's generated
/// `toJson`, so its shape only changes when this file does. It looks like:
///
/// ```json
/// {
///   "format": "trackwize-backup", "formatVersion": 1,
///   "schemaVersion": 3, "appVersion": "2.0.0", "createdAt": 1798260000,
///   "accounts": [{"id": 1, "name": "Cash", ...}], "categories": [...],
///   "transactions": [...], "transfers": [...], "budgets": [...]
/// }
/// ```
///
/// Rows keep their ids, so a transfer still points at its fee and a budget
/// at its category. Dates are Unix seconds, like the database (D17), and
/// money is integer rupiah (D3).
class Backup {
  const Backup({
    required this.createdAt,
    required this.appVersion,
    required this.schemaVersion,
    required this.accounts,
    required this.categories,
    required this.transactions,
    required this.transfers,
    required this.budgets,
  });

  /// Marks a JSON file as a Trackwize backup.
  static const format = 'trackwize-backup';

  /// The version of the file's layout. Bump it only if the layout changes
  /// in a way an older app couldn't read (a renamed key, a new required
  /// table); a new schema alone changes [schemaVersion].
  static const formatVersion = 1;

  final DateTime createdAt;
  final String appVersion;

  /// The database schema the rows follow (`AppDatabase.schemaVersion`).
  final int schemaVersion;

  final List<Account> accounts;
  final List<Category> categories;
  final List<Transaction> transactions;
  final List<Transfer> transfers;
  final List<Budget> budgets;

  /// What the backup holds, as the restore sheet shows it.
  BackupCounts get counts {
    final fees = {for (final t in transfers) ?t.feeTransactionId};
    return BackupCounts(
      accounts: accounts.length,
      categories: categories.length,
      // A transfer's fee is stored as an expense, but the owner sees it as
      // part of the transfer, so it isn't counted as an entry.
      entries: transactions.where((t) => !fees.contains(t.id)).length,
      transfers: transfers.length,
      budgets: budgets.length,
    );
  }

  // Flutter (Dart): `Map<String, Object?>` is what `jsonEncode` takes: string
  // keys and values that are null, numbers, strings, booleans, lists or
  // maps, like a Python dict for `json.dumps`.
  Map<String, Object?> toJson() => {
    'format': format,
    'formatVersion': formatVersion,
    'schemaVersion': schemaVersion,
    'appVersion': appVersion,
    'createdAt': _seconds(createdAt),
    'accounts': [for (final a in accounts) _accountToJson(a)],
    'categories': [for (final c in categories) _categoryToJson(c)],
    'transactions': [for (final t in transactions) _transactionToJson(t)],
    'transfers': [for (final t in transfers) _transferToJson(t)],
    'budgets': [for (final b in budgets) _budgetToJson(b)],
  };

  /// The file's text: JSON, indented by one space so it stays readable.
  String encode() => const JsonEncoder.withIndent(' ').convert(toJson());

  /// Reads a backup file's [text], checking all of it before anything is
  /// restored.
  ///
  /// [currentSchema] is the schema this app's database uses. Throws a
  /// [BackupException] if the text isn't a backup, comes from a newer app,
  /// or is damaged (a missing field, an id pointing nowhere).
  static Backup decode(String text, {required int currentSchema}) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      throw const NotABackupException();
    }
    return fromJson(json, currentSchema: currentSchema);
  }

  /// Like [decode], for JSON already parsed (`jsonDecode`'s result).
  static Backup fromJson(Object? json, {required int currentSchema}) {
    // Flutter (Dart 3): a switch expression tries each pattern in turn.
    // `Map<String, Object?> map` matches only a JSON object and names it;
    // `when` adds a condition, like a Rust match guard.
    final header = switch (json) {
      final Map<String, Object?> map when map['format'] == format => map,
      _ => throw const NotABackupException(),
    };

    // `if (x case pattern)` checks a value's shape and pulls parts out of
    // it in one go, like Rust's `if let`. A map pattern matches when each
    // listed key is there and its value matches: `final int fv` only if it
    // is an int. Other keys may be there too.
    if (header case {
      'formatVersion': final int fv,
      'schemaVersion': final int sv,
      'appVersion': final String appVersion,
      'createdAt': final int createdAt,
    }) {
      if (fv > formatVersion || sv > currentSchema) {
        throw BackupTooNewException(appVersion);
      }
      if (fv < 1 || sv < _firstBackupSchema) {
        throw DamagedBackupException('schema $sv is not a backup schema');
      }
      final rows = _upgrade(header, from: sv);
      final backup = Backup(
        createdAt: _date(createdAt),
        appVersion: appVersion,
        schemaVersion: currentSchema,
        accounts: _table(rows, 'accounts', _accountFromJson),
        categories: _table(rows, 'categories', _categoryFromJson),
        transactions: _table(rows, 'transactions', _transactionFromJson),
        transfers: _table(rows, 'transfers', _transferFromJson),
        budgets: _table(rows, 'budgets', _budgetFromJson),
      );
      backup._checkReferences();
      return backup;
    }
    throw const DamagedBackupException('the header is incomplete');
  }

  /// The schema of the first app that wrote backups (M6).
  static const _firstBackupSchema = 3;

  /// Brings a backup from an older schema up to today's, as the database's
  /// own migration does (D20). Each `if (from < N)` step edits the decoded
  /// JSON in place, for example adding a new column's default to every row.
  /// None yet: schema 3 is the only one backups have been made with.
  static Map<String, Object?> _upgrade(
    Map<String, Object?> json, {
    required int from,
  }) => json;

  /// Throws if any id is used twice in a table, or points at a row that
  /// isn't in the backup, so a restore never fails halfway through on a
  /// foreign key.
  void _checkReferences() {
    final accountIds = _ids('accounts', accounts.map((a) => a.id));
    final categoryIds = _ids('categories', categories.map((c) => c.id));
    final transactionIds = _ids('transactions', transactions.map((t) => t.id));
    _ids('transfers', transfers.map((t) => t.id));
    _ids('budgets', budgets.map((b) => b.id));

    void check(Set<int> ids, int? id, String where) {
      if (id != null && !ids.contains(id)) {
        throw DamagedBackupException('$where points at a missing row ($id)');
      }
    }

    for (final t in transactions) {
      check(accountIds, t.accountId, 'transaction ${t.id}');
      check(categoryIds, t.categoryId, 'transaction ${t.id}');
    }
    for (final t in transfers) {
      check(accountIds, t.fromAccountId, 'transfer ${t.id}');
      check(accountIds, t.toAccountId, 'transfer ${t.id}');
      check(transactionIds, t.feeTransactionId, 'transfer ${t.id}');
    }
    for (final b in budgets) {
      check(categoryIds, b.categoryId, 'budget ${b.id}');
    }
    if (!categories.any((c) => c.systemKey == CategorySystemKey.fees)) {
      throw const DamagedBackupException('there is no Fees category');
    }
  }

  static Set<int> _ids(String table, Iterable<int> ids) {
    final seen = <int>{};
    for (final id in ids) {
      if (!seen.add(id)) {
        throw DamagedBackupException('$table has id $id twice');
      }
    }
    return seen;
  }
}

/// How many rows of each kind a backup (or the phone) holds.
class BackupCounts {
  const BackupCounts({
    required this.accounts,
    required this.categories,
    required this.entries,
    required this.transfers,
    required this.budgets,
  });

  final int accounts;
  final int categories;

  /// Income and expenses, not counting transfer fees.
  final int entries;
  final int transfers;
  final int budgets;

  @override
  bool operator ==(Object other) =>
      other is BackupCounts &&
      other.accounts == accounts &&
      other.categories == categories &&
      other.entries == entries &&
      other.transfers == transfers &&
      other.budgets == budgets;

  @override
  int get hashCode =>
      Object.hash(accounts, categories, entries, transfers, budgets);

  @override
  String toString() =>
      'BackupCounts($accounts accounts, $categories categories, '
      '$entries entries, $transfers transfers, $budgets budgets)';
}

/// Why a file can't be restored. Nothing on the phone has changed when one
/// of these is thrown.
//
// Flutter (Dart): a `sealed` class can only be extended in this file, so a
// `switch` over its subclasses is checked for completeness, like a Rust
// enum's variants.
sealed class BackupException implements Exception {
  const BackupException();
}

/// The file isn't JSON, or isn't a Trackwize backup.
class NotABackupException extends BackupException {
  const NotABackupException();

  @override
  String toString() => 'NotABackupException';
}

/// The file was written by a newer app ([appVersion]) whose schema this app
/// doesn't know. Updating the app fixes it.
class BackupTooNewException extends BackupException {
  const BackupTooNewException(this.appVersion);

  final String appVersion;

  @override
  String toString() => 'BackupTooNewException(from $appVersion)';
}

/// The file says it's a backup, but part of it is missing or wrong.
/// [detail] says where, for logs and tests; the owner sees a general message.
class DamagedBackupException extends BackupException {
  const DamagedBackupException(this.detail);

  final String detail;

  @override
  String toString() => 'DamagedBackupException($detail)';
}

// --- Rows to JSON -----------------------------------------------------------

int _seconds(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;

DateTime _date(int seconds) =>
    DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

Map<String, Object?> _accountToJson(Account a) => {
  'id': a.id,
  'name': a.name,
  'type': a.type.name,
  'openingBalance': a.openingBalance,
  'sortOrder': a.sortOrder,
  'isArchived': a.isArchived,
  'createdAt': _seconds(a.createdAt),
  'iconKey': a.iconKey,
  'colorValue': a.colorValue,
};

Map<String, Object?> _categoryToJson(Category c) => {
  'id': c.id,
  'name': c.name,
  'kind': c.kind.name,
  'iconKey': c.iconKey,
  'colorValue': c.colorValue,
  'sortOrder': c.sortOrder,
  'isArchived': c.isArchived,
  'systemKey': c.systemKey,
  'createdAt': _seconds(c.createdAt),
};

Map<String, Object?> _transactionToJson(Transaction t) => {
  'id': t.id,
  'amount': t.amount,
  'kind': t.kind.name,
  'accountId': t.accountId,
  'categoryId': t.categoryId,
  'occurredAt': _seconds(t.occurredAt),
  'note': t.note,
  'source': t.source.name,
  'rawPayload': t.rawPayload,
  'createdAt': _seconds(t.createdAt),
  'updatedAt': _seconds(t.updatedAt),
};

Map<String, Object?> _transferToJson(Transfer t) => {
  'id': t.id,
  'amount': t.amount,
  'fee': t.fee,
  'fromAccountId': t.fromAccountId,
  'toAccountId': t.toAccountId,
  'feeTransactionId': t.feeTransactionId,
  'occurredAt': _seconds(t.occurredAt),
  'note': t.note,
  'createdAt': _seconds(t.createdAt),
  'updatedAt': _seconds(t.updatedAt),
};

Map<String, Object?> _budgetToJson(Budget b) => {
  'id': b.id,
  'categoryId': b.categoryId,
  'fromMonth': b.fromMonth,
  'amount': b.amount,
  'createdAt': _seconds(b.createdAt),
};

// --- JSON to rows -----------------------------------------------------------

/// The rows of [table], each read by [read]. Throws if the table is missing
/// or a row isn't an object.
List<T> _table<T>(
  Map<String, Object?> json,
  String table,
  T Function(_Fields row) read,
) => switch (json[table]) {
  final List<Object?> rows => [
    // Flutter (Dart): `.indexed` yields (index, value) records, like
    // Python's enumerate(); `(i, row)` takes the record apart.
    for (final (i, row) in rows.indexed)
      switch (row) {
        final Map<String, Object?> fields => read(
          _Fields(fields, '$table[$i]'),
        ),
        _ => throw DamagedBackupException('$table[$i] is not an object'),
      },
  ],
  _ => throw DamagedBackupException('$table is missing'),
};

/// One JSON row, read field by field. Each getter throws a
/// [DamagedBackupException] naming the field if it's missing or of the
/// wrong type, so the checks read as plainly as the fields themselves.
class _Fields {
  _Fields(this._json, this._where);

  final Map<String, Object?> _json;
  final String _where;

  Never _bad(String key, String expected) =>
      throw DamagedBackupException('$_where.$key should be $expected');

  // Flutter (Dart 3): a switch expression matches the value against each
  // pattern in turn; `int v` matches only an int and names it.
  int integer(String key) => switch (_json[key]) {
    final int v => v,
    _ => _bad(key, 'a whole number'),
  };

  int? optionalInteger(String key) => switch (_json[key]) {
    null => null,
    final int v => v,
    _ => _bad(key, 'a whole number or null'),
  };

  String text(String key) => switch (_json[key]) {
    final String v => v,
    _ => _bad(key, 'text'),
  };

  String? optionalText(String key) => switch (_json[key]) {
    null => null,
    final String v => v,
    _ => _bad(key, 'text or null'),
  };

  bool flag(String key) => switch (_json[key]) {
    final bool v => v,
    _ => _bad(key, 'true or false'),
  };

  DateTime date(String key) => _date(integer(key));

  /// An enum stored by name (as the database stores it).
  T byName<T extends Enum>(List<T> values, String key) =>
      values.asNameMap()[text(key)] ??
      _bad(key, 'one of ${values.map((v) => v.name).join(', ')}');
}

Account _accountFromJson(_Fields r) => Account(
  id: r.integer('id'),
  name: r.text('name'),
  type: r.byName(AccountType.values, 'type'),
  openingBalance: r.integer('openingBalance'),
  sortOrder: r.integer('sortOrder'),
  isArchived: r.flag('isArchived'),
  createdAt: r.date('createdAt'),
  iconKey: r.text('iconKey'),
  colorValue: r.integer('colorValue'),
);

Category _categoryFromJson(_Fields r) => Category(
  id: r.integer('id'),
  name: r.text('name'),
  kind: r.byName(CategoryKind.values, 'kind'),
  iconKey: r.text('iconKey'),
  colorValue: r.integer('colorValue'),
  sortOrder: r.integer('sortOrder'),
  isArchived: r.flag('isArchived'),
  systemKey: r.optionalText('systemKey'),
  createdAt: r.date('createdAt'),
);

Transaction _transactionFromJson(_Fields r) => Transaction(
  id: r.integer('id'),
  amount: r.integer('amount'),
  kind: r.byName(CategoryKind.values, 'kind'),
  accountId: r.integer('accountId'),
  categoryId: r.integer('categoryId'),
  occurredAt: r.date('occurredAt'),
  note: r.optionalText('note'),
  source: r.byName(TransactionSource.values, 'source'),
  rawPayload: r.optionalText('rawPayload'),
  createdAt: r.date('createdAt'),
  updatedAt: r.date('updatedAt'),
);

Transfer _transferFromJson(_Fields r) => Transfer(
  id: r.integer('id'),
  amount: r.integer('amount'),
  fee: r.integer('fee'),
  fromAccountId: r.integer('fromAccountId'),
  toAccountId: r.integer('toAccountId'),
  feeTransactionId: r.optionalInteger('feeTransactionId'),
  occurredAt: r.date('occurredAt'),
  note: r.optionalText('note'),
  createdAt: r.date('createdAt'),
  updatedAt: r.date('updatedAt'),
);

Budget _budgetFromJson(_Fields r) => Budget(
  id: r.integer('id'),
  categoryId: r.integer('categoryId'),
  fromMonth: r.integer('fromMonth'),
  amount: r.optionalInteger('amount'),
  createdAt: r.date('createdAt'),
);
