import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trackwize/core/time/clock.dart';
import 'package:trackwize/features/accounts/data/account_repository.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';
import 'package:trackwize/features/transactions/domain/entry_form.dart';
import 'package:trackwize/features/transfers/data/transfer_repository.dart';

/// The values the form opens with. For a new entry (`null`), blanks plus
/// the last account used; for an existing one, its saved values. Null if
/// that entry no longer exists.
//
// Flutter (Riverpod): a FutureProvider runs an async function once and
// exposes the result as an AsyncValue (loading, data or error). It uses
// `ref.read`, not `ref.watch`, on purpose: the form must not reset itself
// if the data changes while you are typing.
final entryFormStartProvider = FutureProvider.autoDispose
    .family<EntryValues?, EntryRef?>((ref, target) async {
      if (target == null) return _newEntry(ref);
      return switch (target.type) {
        EntryType.transaction => _savedTransaction(ref, target.id),
        EntryType.transfer => _savedTransfer(ref, target.id),
      };
    });

Future<EntryValues> _newEntry(Ref ref) async {
  final now = ref.read(clockProvider)();
  final accounts = await ref.read(accountRepositoryProvider).getAll();
  final lastUsed = await ref
      .read(transactionRepositoryProvider)
      .lastUsedAccountId();

  // The last account used, if it's still active; otherwise the first one.
  final start = accounts.any((a) => a.id == lastUsed)
      ? lastUsed
      : accounts.firstOrNull?.id;
  final other = accounts.where((a) => a.id != start).firstOrNull?.id;

  return EntryValues(
    mode: EntryMode.expense,
    occurredAt: now,
    accountId: start,
    fromAccountId: start,
    toAccountId: other,
  );
}

Future<EntryValues?> _savedTransaction(Ref ref, int id) async {
  final transactions = ref.read(transactionRepositoryProvider);
  final transaction = await transactions.getById(id);
  // A transfer's fee is edited through its transfer (D16).
  if (transaction == null || await transactions.isTransferFee(id)) {
    return null;
  }
  return EntryValues(
    mode: EntryMode.of(transaction.kind),
    occurredAt: transaction.occurredAt,
    amount: transaction.amount,
    note: transaction.note ?? '',
    categoryId: transaction.categoryId,
    accountId: transaction.accountId,
  );
}

Future<EntryValues?> _savedTransfer(Ref ref, int id) async {
  final transfer = await ref.read(transferRepositoryProvider).getById(id);
  if (transfer == null) return null;
  return EntryValues(
    mode: EntryMode.transfer,
    occurredAt: transfer.occurredAt,
    amount: transfer.amount,
    note: transfer.note ?? '',
    fromAccountId: transfer.fromAccountId,
    toAccountId: transfer.toAccountId,
    fee: transfer.fee,
  );
}
