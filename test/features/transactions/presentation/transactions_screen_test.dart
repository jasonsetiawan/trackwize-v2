import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/theme/app_colors.dart';
import 'package:trackwize/core/theme/app_theme.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';
import 'package:trackwize/features/transactions/presentation/transactions_screen.dart';
import 'package:trackwize/features/transfers/data/transfer_repository.dart';

import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

void main() {
  /// Shows the Transactions screen on a tall phone-width surface, so a whole
  /// month fits without scrolling.
  Future<void> pumpScreen(WidgetTester tester, AppDatabase db) async {
    // Flutter (testing): `tester.view` is the fake screen. Logical size =
    // physical size / devicePixelRatio.
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(412, 2000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(db),
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const Scaffold(body: TransactionsScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Adds the sample month from the mockup (testNow is 20 December).
  Future<void> addSampleMonth(AppDatabase db) async {
    final transactions = TransactionRepository(db);
    final cash = await cashAccountId(db);
    final bca = await bcaAccountId(db);
    await transactions.add(
      amount: 25000,
      accountId: cash,
      categoryId: await categoryId(db, 'Food & Drinks'),
      occurredAt: DateTime(2026, 12, 20, 12),
      note: 'Lunch at Warteg Bahari',
    );
    // No description: the row falls back to the category's name.
    await transactions.add(
      amount: 62000,
      accountId: bca,
      categoryId: await categoryId(db, 'Groceries'),
      occurredAt: DateTime(2026, 12, 20, 18),
    );
    await TransferRepository(db).add(
      amount: 500000,
      fee: 2500,
      fromAccountId: bca,
      toAccountId: cash,
      occurredAt: DateTime(2026, 12, 19, 10),
      note: 'ATM withdrawal',
    );
    await transactions.add(
      amount: 8500000,
      accountId: bca,
      categoryId: await categoryId(db, 'Salary'),
      occurredAt: DateTime(2026, 12, 1, 9),
      note: 'December salary',
    );
  }

  testWidgetsWithDb('an empty month says so, with zero totals', (
    tester,
    db,
  ) async {
    await pumpScreen(tester, db);

    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('A fresh month'), findsOneWidget);
    // Net, income and spent.
    expect(find.text('Rp 0'), findsNWidgets(3));
  });

  testWidgetsWithDb('lists the month by day, newest first', (tester, db) async {
    await addSampleMonth(db);
    await pumpScreen(tester, db);

    expect(find.text('A fresh month'), findsNothing);
    // Day headers, top to bottom.
    final today = tester.getTopLeft(find.text('Today')).dy;
    final yesterday = tester.getTopLeft(find.text('Yesterday')).dy;
    final first = tester.getTopLeft(find.text('Tue, 1 Dec')).dy;
    expect(today < yesterday && yesterday < first, isTrue);

    // Today: two expenses and their total.
    expect(find.text('Lunch at Warteg Bahari'), findsOneWidget);
    expect(find.text('Food & Drinks · Cash'), findsOneWidget);
    expect(find.text('-Rp 25.000'), findsOneWidget);
    expect(find.text('-Rp 87.000'), findsOneWidget);
    // Groceries has no description, so its title is the category.
    expect(find.text('Groceries'), findsOneWidget);

    // Yesterday: the transfer, with its fee inside the row. The day's total
    // is just the fee: moving money between accounts isn't spending.
    expect(find.text('BCA → Cash'), findsOneWidget);
    expect(find.text('ATM withdrawal'), findsOneWidget);
    expect(find.text('Rp 500.000'), findsOneWidget);
    expect(find.text('+ Rp 2.500 fee'), findsOneWidget);
    expect(find.text('-Rp 2.500'), findsOneWidget);
    expect(find.text('Fees'), findsNothing);

    // Header card: spent includes the fee.
    expect(find.text('+Rp 8.410.500'), findsOneWidget);
    expect(find.text('Rp 8.500.000'), findsOneWidget);
    expect(find.text('Rp 89.500'), findsOneWidget);
  });

  testWidgetsWithDb('colours expenses and income by role', (tester, db) async {
    await addSampleMonth(db);
    await pumpScreen(tester, db);

    final colors = AppColors.of(
      tester.element(find.byType(TransactionsScreen)),
    );
    Color? colourOf(String text) =>
        tester.widget<Text>(find.text(text)).style?.color;
    expect(colourOf('-Rp 25.000'), colors.moneyOut);
    // The salary row. Its day header above shows the same text, so take the
    // last match (the row comes after the header).
    final salary = tester.widget<Text>(find.text('+Rp 8.500.000').last);
    expect(salary.style?.color, colors.moneyIn);
  });

  testWidgetsWithDb('the arrows step through months', (tester, db) async {
    await TransactionRepository(db).add(
      amount: 99000,
      accountId: await cashAccountId(db),
      categoryId: await categoryId(db, 'Snacks'),
      occurredAt: DateTime(2026, 11, 30, 21),
      note: 'Late-night martabak',
    );
    await pumpScreen(tester, db);
    expect(find.text('Late-night martabak'), findsNothing);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('Late-night martabak'), findsOneWidget);
    // 30 November is a Monday, more than a day before "today".
    expect(find.text('Mon, 30 Nov'), findsOneWidget);

    await tester.tap(find.byTooltip('Next month'));
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(find.text('January 2027'), findsOneWidget);
    expect(find.text('A fresh month'), findsOneWidget);
  });
}
