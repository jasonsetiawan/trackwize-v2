import 'package:flutter/foundation.dart' show immutable;
import 'package:trackwize/core/db/enums.dart';
import 'package:trackwize/core/formatting/dates.dart';
import 'package:trackwize/core/formatting/money.dart';

/// The switch at the top of the form.
enum EntryMode {
  expense('Expense'),
  income('Income'),
  transfer('Transfer');

  const EntryMode(this.label);

  final String label;

  /// The categories this mode picks from; none for a transfer.
  CategoryKind? get categoryKind => switch (this) {
    EntryMode.expense => CategoryKind.expense,
    EntryMode.income => CategoryKind.income,
    EntryMode.transfer => null,
  };

  static EntryMode of(CategoryKind kind) => switch (kind) {
    CategoryKind.expense => EntryMode.expense,
    CategoryKind.income => EntryMode.income,
  };
}

/// Which table an entry lives in.
enum EntryType { transaction, transfer }

/// Points at one saved entry, e.g. to open it in the form. Also its address:
/// `/entry/transaction/42`.
//
// Flutter (Dart): Riverpod's `.family` caches one provider per argument, so
// an argument needs value equality (`==` and `hashCode`), like a key in a
// Rust HashMap needs `Eq + Hash`.
@immutable
class EntryRef {
  const EntryRef(this.type, this.id);

  const EntryRef.transaction(this.id) : type = EntryType.transaction;
  const EntryRef.transfer(this.id) : type = EntryType.transfer;

  final EntryType type;
  final int id;

  /// Parses the two path segments, or returns null if they aren't valid.
  static EntryRef? tryParse(String? type, String? id) {
    final parsedId = int.tryParse(id ?? '');
    final parsedType = EntryType.values.asNameMap()[type];
    if (parsedId == null || parsedType == null) return null;
    return EntryRef(parsedType, parsedId);
  }

  @override
  bool operator ==(Object other) =>
      other is EntryRef && other.type == type && other.id == id;

  @override
  int get hashCode => Object.hash(type, id);

  @override
  String toString() => 'EntryRef(${type.name}, $id)';
}

/// What the form starts with: blanks and sensible defaults for a new entry,
/// or a saved entry's values for editing.
@immutable
class EntryValues {
  const EntryValues({
    required this.mode,
    required this.occurredAt,
    this.amount = 0,
    this.note = '',
    this.categoryId,
    this.accountId,
    this.fromAccountId,
    this.toAccountId,
    this.fee = 0,
  });

  final EntryMode mode;
  final DateTime occurredAt;
  final int amount;
  final String note;
  final int? categoryId;

  /// The account of an expense or income.
  final int? accountId;

  /// The accounts of a transfer.
  final int? fromAccountId;
  final int? toAccountId;
  final int fee;
}

/// The form's error messages, one slot per place they are shown. Null
/// means no error there.
@immutable
class EntryErrors {
  const EntryErrors({this.amount, this.category, this.accounts});

  static const none = EntryErrors();

  final String? amount;
  final String? category;
  final String? accounts;

  bool get isEmpty => amount == null && category == null && accounts == null;

  /// All the problems as one sentence, top to bottom, for the message that
  /// pops up on Save: "Enter an amount above 0 and pick a category".
  String get summary {
    // Dart: `?x` in a list literal adds x only when it isn't null, like
    // Python's `[x for x in (a, b, c) if x is not None]`.
    final parts = [?amount, ?category, ?accounts];
    final rest = [
      for (final part in parts.skip(1))
        part[0].toLowerCase() + part.substring(1),
    ];
    return switch (rest) {
      [] => parts.firstOrNull ?? '',
      [final only] => '${parts.first} and $only',
      _ =>
        '${parts.first}, ${rest.take(rest.length - 1).join(', ')} '
            'and ${rest.last}',
    };
  }
}

/// A transfer's From and To after [picked] is chosen for one side
/// ([forFrom] says which). Picking the account the other side already has
/// swaps the two, so the form never holds the same account twice: From
/// Cash, To BCA, then To = Cash gives From BCA, To Cash.
({int? from, int? to}) pickTransferAccount({
  required int? from,
  required int? to,
  required int picked,
  required bool forFrom,
}) => switch (forFrom) {
  true when picked == to => (from: picked, to: from),
  true => (from: picked, to: to),
  false when picked == from => (from: to, to: picked),
  false => (from: from, to: picked),
};

/// Checks the form before saving. The repositories check the same rules
/// again; this gives the friendlier message next to the field.
EntryErrors validateEntry({
  required EntryMode mode,
  required int amount,
  int? categoryId,
  int? accountId,
  int? fromAccountId,
  int? toAccountId,
}) {
  final transfer = mode == EntryMode.transfer;
  return EntryErrors(
    amount: amount > 0 ? null : 'Enter an amount above 0',
    category: !transfer && categoryId == null ? 'Pick a category' : null,
    accounts: switch (transfer) {
      false when accountId == null => 'Pick an account',
      true when fromAccountId == null || toAccountId == null =>
        'Pick both accounts',
      true when fromAccountId == toAccountId => 'Pick two different accounts',
      _ => null,
    },
  );
}

/// What the delete sheet says about a saved entry, e.g. "Delete this
/// expense?" and "Lunch, Rp 25.000 from Cash on 20 Dec. This can't be
/// undone."
({String title, String body}) deleteSummary({
  required EntryMode mode,
  required int amount,
  required String note,
  required DateTime occurredAt,
  required DateTime today,
  String? categoryName,
  String? accountName,
  String? fromName,
  String? toName,
  int fee = 0,
}) {
  final money = formatRupiah(amount);
  final on = formatShortDate(occurredAt, today: today);
  const undo = "This can't be undone.";
  final title = 'Delete this ${mode.label.toLowerCase()}?';

  if (mode == EntryMode.transfer) {
    final what = note.isEmpty ? '' : '$note, ';
    final feeNote = fee > 0
        ? ' Its ${formatRupiah(fee)} fee is deleted too.'
        : '';
    return (
      title: title,
      body: '$what$money from $fromName to $toName on $on.$feeNote $undo',
    );
  }

  final what = note.isEmpty ? categoryName : note;
  final direction = mode == EntryMode.income ? 'into' : 'from';
  return (
    title: title,
    body: '$what, $money $direction $accountName on $on. $undo',
  );
}
