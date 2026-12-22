// `show` imports one name only: foundation also has a `Category` annotation
// that would clash with the database's Category row class.
import 'package:flutter/foundation.dart' show immutable;
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/formatting/money.dart';
import 'package:trackwize/features/transactions/domain/entry_form.dart';

/// One row of the Transactions list: an income or expense, or a transfer.
//
// Flutter (Dart): a `sealed` class can only be extended in this file, so the
// compiler knows every subtype. A `switch` over an Entry must handle both
// cases or it won't compile, like matching a Rust enum.
@immutable
sealed class Entry {
  const Entry();

  DateTime get occurredAt;

  /// Breaks ties between entries at the same moment: newer rows first.
  int get id;

  /// What this entry does to the day's total: income adds, an expense
  /// subtracts, and a transfer only subtracts its fee (moving money between
  /// your own accounts is neither income nor spending).
  int get dayEffect;

  /// Where this entry is saved, to open it in the form.
  EntryRef get ref;

  /// The row's main line: the description, or what it is.
  String get title;

  /// The amount moved, without sign (a transfer's fee not included).
  int get amount;
}

/// An income or expense, with the category and account it belongs to.
final class TransactionEntry extends Entry {
  const TransactionEntry({
    required this.transaction,
    required this.category,
    required this.account,
  });

  final Transaction transaction;
  final Category category;
  final Account account;

  bool get isIncome => transaction.kind == CategoryKind.income;

  @override
  DateTime get occurredAt => transaction.occurredAt;

  @override
  int get id => transaction.id;

  @override
  int get dayEffect => isIncome ? transaction.amount : -transaction.amount;

  @override
  EntryRef get ref => EntryRef.transaction(transaction.id);

  // The description leads; without one, the category does.
  @override
  String get title => transaction.note ?? category.name;

  @override
  int get amount => transaction.amount;
}

/// Money moved between two accounts. Its fee, if any, is shown inside this
/// row instead of as a separate expense.
final class TransferEntry extends Entry {
  const TransferEntry({
    required this.transfer,
    required this.from,
    required this.to,
  });

  final Transfer transfer;
  final Account from;
  final Account to;

  @override
  DateTime get occurredAt => transfer.occurredAt;

  @override
  int get id => transfer.id;

  @override
  int get dayEffect => -transfer.fee;

  @override
  EntryRef get ref => EntryRef.transfer(transfer.id);

  @override
  String get title => '${from.name} → ${to.name}';

  @override
  int get amount => transfer.amount;
}

/// The entries of one calendar day, newest first.
@immutable
class DayGroup {
  const DayGroup({required this.day, required this.entries});

  /// Midnight (local time) at the start of the day.
  final DateTime day;
  final List<Entry> entries;

  /// Income minus spending (fees included) on this day.
  int get total => entries.fold(0, (sum, e) => sum + e.dayEffect);
}

/// Merges a month's [transactions] and [transfers] into list entries.
///
/// A transfer's fee is stored as its own expense (D16); it is left out here
/// because its transfer row shows it. [categories] and [accounts] must
/// include archived ones, since old entries may still use them.
///
/// An entry whose category or account isn't in the maps is skipped. That
/// only happens for a moment, when one live query has updated and another
/// hasn't yet; the next update brings it back.
List<Entry> buildEntries({
  required List<Transaction> transactions,
  required List<Transfer> transfers,
  required Map<int, Category> categories,
  required Map<int, Account> accounts,
}) {
  final feeIds = {
    for (final tr in transfers)
      if (tr.feeTransactionId != null) tr.feeTransactionId!,
  };
  return [
    for (final t in transactions)
      if (!feeIds.contains(t.id))
        if ((categories[t.categoryId], accounts[t.accountId]) case (
          final category?,
          final account?,
        ))
          TransactionEntry(
            transaction: t,
            category: category,
            account: account,
          ),
    for (final tr in transfers)
      if ((accounts[tr.fromAccountId], accounts[tr.toAccountId]) case (
        final from?,
        final to?,
      ))
        TransferEntry(transfer: tr, from: from, to: to),
  ];
}

/// Groups [entries] by calendar day: newest day first, and newest entry
/// first within a day.
List<DayGroup> groupByDay(List<Entry> entries) {
  final sorted = [...entries]
    ..sort((a, b) {
      final byTime = b.occurredAt.compareTo(a.occurredAt);
      return byTime != 0 ? byTime : b.id.compareTo(a.id);
    });
  final groups = <DayGroup>[];
  for (final e in sorted) {
    final day = DateTime(
      e.occurredAt.year,
      e.occurredAt.month,
      e.occurredAt.day,
    );
    if (groups.isEmpty || groups.last.day != day) {
      groups.add(DayGroup(day: day, entries: [e]));
    } else {
      groups.last.entries.add(e);
    }
  }
  return groups;
}

/// What the sheet says before deleting the selected [entries], e.g.
/// "Delete 2 entries?" and "Lunch and Coffee, Rp 43.000 in total. This
/// can't be undone." It names two entries, then counts the rest.
({String title, String body}) deleteManySummary(List<Entry> entries) {
  final n = entries.length;
  final names = [for (final e in entries) e.title];
  final named = switch (names) {
    [final one] => one,
    [final a, final b] => '$a and $b',
    [final a, final b, ...] => '$a, $b and ${n - 2} more',
    [] => '',
  };
  final total = formatRupiah(entries.fold(0, (sum, e) => sum + e.amount));
  final money = n == 1 ? total : '$total in total';
  final fees = entries.any((e) => e is TransferEntry && e.transfer.fee > 0)
      ? ' Transfer fees are deleted too.'
      : '';
  return (
    title: n == 1 ? 'Delete 1 entry?' : 'Delete $n entries?',
    body: "$named, $money.$fees This can't be undone.",
  );
}
