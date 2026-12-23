import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/app.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';
import 'package:trackwize/features/transactions/presentation/entry_form_screen.dart';
import 'package:trackwize/features/transfers/data/transfer_repository.dart';

import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

// Long-press a row to start selecting, tap more, then delete them all after
// one confirmation.

void main() {
  Future<void> startApp(WidgetTester tester, AppDatabase db) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(412, 1400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(overrides: testOverrides(db), child: const TrackwizeApp()),
    );
    await tester.pumpAndSettle();
  }

  /// Lunch and Coffee today, and an ATM withdrawal with a fee yesterday.
  Future<void> addEntries(AppDatabase db) async {
    final transactions = TransactionRepository(db);
    final cash = await cashAccountId(db);
    final food = await categoryId(db, 'Food & Drinks');
    await transactions.add(
      amount: 25000,
      accountId: cash,
      categoryId: food,
      occurredAt: DateTime(2026, 12, 20, 12),
      note: 'Lunch',
    );
    await transactions.add(
      amount: 18000,
      accountId: cash,
      categoryId: food,
      occurredAt: DateTime(2026, 12, 20, 8),
      note: 'Coffee',
    );
    await TransferRepository(db).add(
      amount: 500000,
      fee: 2500,
      fromAccountId: await bcaAccountId(db),
      toAccountId: cash,
      occurredAt: DateTime(2026, 12, 19, 10),
      note: 'ATM withdrawal',
    );
  }

  Future<void> longPress(WidgetTester tester, String text) async {
    await tester.longPress(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder addButton() => find.bySemanticsLabel('Add entry');

  testWidgetsWithDb('long-press starts selecting; taps pick and unpick', (
    tester,
    db,
  ) async {
    await addEntries(db);
    await startApp(tester, db);
    expect(addButton(), findsOneWidget);

    await longPress(tester, 'Lunch');
    expect(find.text('1 selected'), findsOneWidget);
    // The month bar and the + button make way.
    expect(find.text('December 2026'), findsNothing);
    expect(addButton(), findsNothing);

    // While selecting, a tap picks instead of opening the form.
    await tap(tester, find.text('Coffee'));
    expect(find.byType(EntryFormScreen), findsNothing);
    expect(find.text('2 selected'), findsOneWidget);
    await tap(tester, find.text('Coffee'));
    expect(find.text('1 selected'), findsOneWidget);

    // Unpicking the last one stops selecting.
    await tap(tester, find.text('Lunch'));
    expect(find.text('December 2026'), findsOneWidget);
    expect(addButton(), findsOneWidget);
  });

  testWidgetsWithDb('✕ and the back gesture stop selecting', (
    tester,
    db,
  ) async {
    await addEntries(db);
    await startApp(tester, db);

    await longPress(tester, 'Lunch');
    await tap(tester, find.byTooltip('Stop selecting'));
    expect(find.text('December 2026'), findsOneWidget);

    await longPress(tester, 'Lunch');
    // Flutter (testing): handlePopRoute is what Android's back gesture
    // calls; PopScope turns it into "stop selecting".
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
  });

  testWidgetsWithDb('asks once; Cancel keeps them, Delete removes them all', (
    tester,
    db,
  ) async {
    await addEntries(db);
    await startApp(tester, db);

    await longPress(tester, 'Lunch');
    await tap(tester, find.text('Coffee'));
    await tap(tester, find.byTooltip('Delete selected'));
    expect(find.text('Delete 2 entries?'), findsOneWidget);
    expect(
      find.text("Lunch and Coffee, Rp 43.000 in total. This can't be undone."),
      findsOneWidget,
    );

    await tap(tester, find.text('Cancel'));
    expect(find.text('2 selected'), findsOneWidget);
    expect(await db.select(db.transactions).get(), hasLength(3));

    await tap(tester, find.byTooltip('Delete selected'));
    await tap(tester, find.text('Delete 2 entries'));
    expect(find.text('Lunch'), findsNothing);
    expect(find.text('Coffee'), findsNothing);
    expect(find.text('ATM withdrawal'), findsOneWidget);
    // Back to browsing.
    expect(find.text('December 2026'), findsOneWidget);
    expect(addButton(), findsOneWidget);
  });

  testWidgetsWithDb('the sheet warns about each account left below Rp 0', (
    tester,
    db,
  ) async {
    final cash = await cashAccountId(db);
    final bca = await bcaAccountId(db);
    final transactions = TransactionRepository(db);
    final salary = await categoryId(db, 'Salary');
    final food = await categoryId(db, 'Food & Drinks');
    // Each account spends its opening balance plus its salary.
    for (final account in [cash, bca]) {
      await transactions.add(
        amount: 1000000,
        accountId: account,
        categoryId: salary,
        occurredAt: DateTime(2026, 12, 1, 9),
        note: account == cash ? 'Cash pay' : 'BCA pay',
      );
      await transactions.add(
        amount: 10500000,
        accountId: account,
        categoryId: food,
        occurredAt: DateTime(2026, 12, 2, 9),
      );
    }
    await startApp(tester, db);

    await longPress(tester, 'Cash pay');
    await tap(tester, find.text('BCA pay'));
    await tap(tester, find.byTooltip('Delete selected'));
    expect(find.text('Cash would go to -Rp 500.000'), findsOneWidget);
    expect(find.text('BCA would go to -Rp 500.000'), findsOneWidget);
    await tap(tester, find.text('Delete 2 entries'));
    expect(find.text('Cash pay'), findsNothing);
  });

  testWidgetsWithDb('a selected transfer takes its fee with it', (
    tester,
    db,
  ) async {
    await addEntries(db);
    await startApp(tester, db);

    await longPress(tester, 'ATM withdrawal');
    await tap(tester, find.byTooltip('Delete selected'));
    expect(
      find.text(
        'BCA → Cash, Rp 500.000. Transfer fees are deleted too. '
        "This can't be undone.",
      ),
      findsOneWidget,
    );
    await tap(tester, find.text('Delete 1 entry'));

    expect(find.text('ATM withdrawal'), findsNothing);
    expect(await db.select(db.transfers).get(), isEmpty);
    // Lunch and Coffee stay; the fee expense is gone.
    expect(await db.select(db.transactions).get(), hasLength(2));
  });
}
