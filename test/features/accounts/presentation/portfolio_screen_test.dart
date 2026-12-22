import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/app.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';
import 'package:trackwize/features/transfers/data/transfer_repository.dart';

import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

// The Portfolio tab: the total, the share bar and a card per account, all
// live from the database.

void main() {
  Future<void> openPortfolio(WidgetTester tester, AppDatabase db) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(412, 900);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(overrides: testOverrides(db), child: const TrackwizeApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tab-Portfolio')));
    await tester.pumpAndSettle();
  }

  testWidgetsWithDb('a fresh install shows Rp 0 and no share bar', (
    tester,
    db,
  ) async {
    await openPortfolio(tester, db);

    expect(find.text('Total balance'), findsOneWidget);
    // The total and both seeded accounts.
    expect(find.text('Rp 0'), findsNWidgets(3));
    expect(find.text('Cash · Cash'), findsOneWidget);
    expect(find.text('BCA · Bank'), findsOneWidget);
    // No account holds money, so there is nothing to split.
    expect(find.bySemanticsLabel(RegExp('^Share of the total')), findsNothing);
  });

  testWidgetsWithDb('balances, total and shares follow the entries', (
    tester,
    db,
  ) async {
    final cash = await cashAccountId(db);
    final bca = await bcaAccountId(db);
    final transactions = TransactionRepository(db);
    await transactions.add(
      amount: 6000000,
      accountId: bca,
      categoryId: await categoryId(db, 'Salary'),
      occurredAt: DateTime(2026, 12, 1, 9),
    );
    await transactions.add(
      amount: 43000,
      accountId: cash,
      categoryId: await categoryId(db, 'Food & Drinks'),
      occurredAt: DateTime(2026, 12, 20, 12),
    );
    // BCA → Cash 300.000 with a 2.500 fee.
    await TransferRepository(db).add(
      amount: 300000,
      fee: 2500,
      fromAccountId: bca,
      toAccountId: cash,
      occurredAt: DateTime(2026, 12, 19, 10),
    );
    await openPortfolio(tester, db);

    // BCA: 6.000.000 − 300.000 − 2.500. Cash: 300.000 − 43.000.
    expect(find.text('Rp 5.697.500'), findsOneWidget);
    expect(find.text('Rp 257.000'), findsOneWidget);
    expect(find.text('Rp 5.954.500'), findsOneWidget);
    expect(find.text('BCA 96%'), findsOneWidget);
    expect(find.text('Cash 4%'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Share of the total: BCA 96%, Cash 4%'),
      findsOneWidget,
    );

    // A new entry updates the tab without leaving it.
    await transactions.add(
      amount: 57000,
      accountId: cash,
      categoryId: await categoryId(db, 'Food & Drinks'),
      occurredAt: DateTime(2026, 12, 21, 12),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rp 200.000'), findsOneWidget);
    expect(find.text('Rp 5.897.500'), findsOneWidget);
  });
}
