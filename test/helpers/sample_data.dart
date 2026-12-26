import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/accounts/data/account_repository.dart';
import 'package:trackwize/features/budgets/data/budget_repository.dart';
import 'package:trackwize/features/categories/data/category_repository.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';
import 'package:trackwize/features/transfers/data/transfer_repository.dart';

import 'test_database.dart';

/// A note with the characters a file format can trip on: a comma, quotes,
/// a line break and an emoji.
const trickyNote = 'Lunch, with "extra" sambal\nand 🌶️';

/// Fills a test database (from [openTestDatabase]) with one of every kind of
/// row the app writes, through the real repositories:
///
/// - accounts: seeded Cash and BCA, GoPay (an e-wallet), a credit card, and
///   an archived "Old wallet"
/// - an archived expense category, Hobbies, with an entry in it
/// - December 2026 entries: a lunch in Cash ([trickyNote]), the salary into
///   BCA, an OCR expense with its raw text, a credit-card purchase
/// - a November 2026 expense
/// - transfers: BCA → GoPay with a Rp 2.500 fee, Cash → BCA without one
/// - budgets: Groceries from Nov, cleared from Dec; Snacks from Dec
Future<void> fillSampleData(AppDatabase db) async {
  final accounts = AccountRepository(db);
  final categories = CategoryRepository(db);
  final entries = TransactionRepository(db);
  final transfers = TransferRepository(db);
  final budgets = BudgetRepository(db);

  final cash = await cashAccountId(db);
  final bca = await bcaAccountId(db);
  final gopay = await accounts.add(
    name: 'GoPay',
    type: AccountType.ewallet,
    openingBalance: 50000,
  );
  final card = await accounts.add(name: 'Visa', type: AccountType.credit);
  final oldWallet = await accounts.add(
    name: 'Old wallet',
    type: AccountType.cash,
  );
  await accounts.setArchived(oldWallet, archived: true);

  final hobbies = await categories.add(
    name: 'Hobbies',
    kind: CategoryKind.expense,
    iconKey: 'palette',
    colorValue: 0xFFFFCC80,
  );
  await entries.add(
    amount: 120000,
    accountId: cash,
    categoryId: hobbies,
    occurredAt: DateTime(2026, 11, 14, 16, 0),
  );
  await categories.setArchived(hobbies, archived: true);

  final food = await categoryId(db, 'Food & Drinks');
  await entries.add(
    amount: 25000,
    accountId: cash,
    categoryId: food,
    occurredAt: DateTime(2026, 12, 26, 12, 10),
    note: trickyNote,
  );
  await entries.add(
    amount: 8500000,
    accountId: bca,
    categoryId: await categoryId(db, 'Salary'),
    occurredAt: DateTime(2026, 12, 1, 8, 0),
    note: 'December salary',
  );
  await entries.add(
    amount: 87500,
    accountId: bca,
    categoryId: await categoryId(db, 'Groceries'),
    occurredAt: DateTime(2026, 12, 20, 18, 45),
    source: TransactionSource.ocr,
    rawPayload: 'SUPERINDO\nTOTAL 87.500',
  );
  await entries.add(
    amount: 300000,
    accountId: card,
    categoryId: await categoryId(db, 'Entertainment'),
    occurredAt: DateTime(2026, 12, 12, 20, 30),
  );

  await transfers.add(
    amount: 500000,
    fromAccountId: bca,
    toAccountId: gopay,
    occurredAt: DateTime(2026, 12, 25, 9, 0),
    fee: 2500,
    note: 'Top up',
  );
  await transfers.add(
    amount: 100000,
    fromAccountId: cash,
    toAccountId: bca,
    occurredAt: DateTime(2026, 12, 3, 10, 0),
  );

  final groceries = await categoryId(db, 'Groceries');
  await budgets.setBudget(groceries, 600000, from: Month(2026, 11));
  await budgets.setBudget(groceries, null, from: Month(2026, 12));
  await budgets.setBudget(
    await categoryId(db, 'Snacks'),
    150000,
    from: Month(2026, 12),
  );
}
