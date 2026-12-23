import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/app.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/router/app_router.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';
import 'package:trackwize/features/transactions/domain/entry_form.dart';
import 'package:trackwize/features/transactions/presentation/entry_form_screen.dart';
import 'package:trackwize/features/transfers/data/transfer_repository.dart';

import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

// These tests drive the whole app, as you would: tap +, fill in the form,
// Save, then check the list.

void main() {
  /// Starts the app on a tall phone-width screen, so the whole form fits.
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

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> openNewEntry(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Add entry'));
    await tester.pumpAndSettle();
  }

  Finder amountField() => find.byKey(const ValueKey('amount'));
  Finder descriptionField() => find.byKey(const ValueKey('description'));

  /// [finder], but only inside the form, not in a pop-up message.
  Finder inForm(Finder finder) =>
      find.descendant(of: find.byType(SingleChildScrollView), matching: finder);

  /// Picks [name] in the account sheet that is open.
  Future<void> pickInSheet(WidgetTester tester, String name) async {
    await tester.tap(
      find.descendant(of: find.byType(BottomSheet), matching: find.text(name)),
    );
    await tester.pumpAndSettle();
  }

  testWidgetsWithDb('adds an expense and shows it in the list', (
    tester,
    db,
  ) async {
    await startApp(tester, db);
    await openNewEntry(tester);
    expect(find.text('New entry'), findsOneWidget);
    // The date starts as today, the account as the first one.
    expect(find.text('Today, 20 Dec'), findsOneWidget);
    expect(find.text('Cash'), findsOneWidget);

    await tester.enterText(amountField(), '25000');
    expect(find.text('25.000'), findsOneWidget);
    await tester.enterText(descriptionField(), 'Lunch at Warteg Bahari');
    await tapText(tester, 'Food & Drinks');
    await tapText(tester, 'Save');

    expect(find.byType(EntryFormScreen), findsNothing);
    expect(find.text('Lunch at Warteg Bahari'), findsOneWidget);
    expect(find.text('Food & Drinks · Cash'), findsOneWidget);
    // The row, its day's total and the month's net.
    expect(find.text('-Rp 25.000'), findsNWidgets(3));
  });

  testWidgetsWithDb('shows what is missing, and clears it once fixed', (
    tester,
    db,
  ) async {
    await startApp(tester, db);
    await openNewEntry(tester);

    await tapText(tester, 'Save');
    expect(find.text('Enter an amount above 0'), findsOneWidget);
    expect(find.text('Pick a category'), findsOneWidget);
    expect(find.byType(EntryFormScreen), findsOneWidget);

    await tester.enterText(amountField(), '18000');
    await tester.pump();
    expect(find.text('Enter an amount above 0'), findsNothing);
    await tapText(tester, 'Snacks');
    expect(find.text('Pick a category'), findsNothing);

    await tapText(tester, 'Save');
    // The row, its day's total and the month's net.
    expect(find.text('-Rp 18.000'), findsNWidgets(3));
  });

  ScrollableState formScroll(WidgetTester tester) =>
      tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(EntryFormScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );

  bool amountHasFocus(WidgetTester tester) =>
      tester.widget<TextField>(amountField()).focusNode!.hasFocus;

  testWidgetsWithDb(
    'Save with problems says what is missing and focuses Amount',
    (tester, db) async {
      await startApp(tester, db);
      await openNewEntry(tester);
      // Move the focus away first, to see Save bring it back.
      await tester.tap(descriptionField());
      await tester.pump();
      expect(amountHasFocus(tester), isFalse);

      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(amountHasFocus(tester), isTrue);
      // The messages under the fields, with their icons.
      expect(find.text('Enter an amount above 0'), findsOneWidget);
      expect(
        inForm(find.byIcon(Icons.error_outline_rounded)),
        findsNWidgets(2),
      );

      // A message pops up above Save, naming both.
      await tester.pump(const Duration(milliseconds: 400));
      final snack = find.text('Enter an amount above 0 and pick a category');
      expect(snack, findsOneWidget);
      expect(
        tester.getRect(snack).bottom,
        lessThan(tester.getRect(find.text('Save')).top),
      );
      // Amount was already in view, so the form didn't scroll.
      expect(formScroll(tester).position.pixels, 0);

      // Saving again shows it again, without queueing a second one.
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(snack, findsOneWidget);
      // It goes by itself after a few seconds.
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(snack, findsNothing);
    },
  );

  testWidgetsWithDb(
    'a missing category closes the keyboard and shows the grid',
    (tester, db) async {
      // A short screen, so the grid starts below the fold.
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(412, 700);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: testOverrides(db),
          child: const TrackwizeApp(),
        ),
      );
      await tester.pumpAndSettle();
      await openNewEntry(tester);

      await tester.enterText(amountField(), '18000');
      await tester.pump();
      expect(amountHasFocus(tester), isTrue);
      await tapText(tester, 'Save');

      expect(amountHasFocus(tester), isFalse);
      expect(find.text('Enter an amount above 0'), findsNothing);
      expect(formScroll(tester).position.pixels, greaterThan(0));
      // The message under the grid has been scrolled into view, above
      // the Save button.
      final message = tester.getRect(inForm(find.text('Pick a category')));
      expect(message.top, greaterThanOrEqualTo(0));
      expect(
        message.bottom,
        lessThanOrEqualTo(tester.getRect(find.text('Save')).top),
      );
    },
  );

  testWidgetsWithDb('income uses the income categories', (tester, db) async {
    await startApp(tester, db);
    await openNewEntry(tester);
    expect(find.text('Food & Drinks'), findsOneWidget);

    await tapText(tester, 'Income');
    expect(find.text('Food & Drinks'), findsNothing);
    await tester.enterText(amountField(), '8500000');
    await tapText(tester, 'Salary');
    await tapText(tester, 'Save');

    expect(find.text('+Rp 8.500.000'), findsWidgets);
    expect(find.text('Rp 8.500.000'), findsOneWidget);
  });

  testWidgetsWithDb('adds a transfer with a fee', (tester, db) async {
    await startApp(tester, db);
    await openNewEntry(tester);
    await tapText(tester, 'Transfer');
    expect(find.text('Category'), findsNothing);
    expect(find.text('Fee (optional)'), findsOneWidget);

    await tester.enterText(amountField(), '500000');
    await tester.enterText(descriptionField(), 'ATM withdrawal');
    await tester.enterText(find.byKey(const ValueKey('fee')), '2500');

    // Starts Cash → BCA. Picking BCA as From, which To already has,
    // swaps the two instead of holding BCA twice.
    await tester.tap(find.byKey(const ValueKey('from-account')));
    await tester.pumpAndSettle();
    await pickInSheet(tester, 'BCA');
    expect(
      find.text('Saved as a Fees expense from BCA, shown inside the transfer.'),
      findsOneWidget,
    );
    await tapText(tester, 'Save');

    expect(find.text('BCA → Cash'), findsOneWidget);
    expect(find.text('+ Rp 2.500 fee'), findsOneWidget);
    expect(find.text('Rp 2.500'), findsOneWidget); // Spent: just the fee.
  });

  testWidgetsWithDb('the swap button reverses a transfer', (tester, db) async {
    await startApp(tester, db);
    await openNewEntry(tester);
    await tapText(tester, 'Transfer');
    await tester.enterText(amountField(), '300000');
    await tester.enterText(find.byKey(const ValueKey('fee')), '1000');

    Finder side(String k, String name) =>
        find.descendant(of: find.byKey(ValueKey(k)), matching: find.text(name));
    expect(side('from-account', 'Cash'), findsOneWidget);
    expect(side('to-account', 'BCA'), findsOneWidget);

    await tester.tap(find.byTooltip('Swap From and To'));
    await tester.pumpAndSettle();
    expect(side('from-account', 'BCA'), findsOneWidget);
    expect(side('to-account', 'Cash'), findsOneWidget);
    // The amount and fee stay.
    expect(find.text('300.000'), findsOneWidget);
    expect(find.text('1.000'), findsOneWidget);

    await tapText(tester, 'Save');
    expect(find.text('BCA → Cash'), findsOneWidget);
  });

  testWidgetsWithDb('tapping a row edits it; it stays a transaction', (
    tester,
    db,
  ) async {
    await TransactionRepository(db).add(
      amount: 25000,
      accountId: await cashAccountId(db),
      categoryId: await categoryId(db, 'Food & Drinks'),
      occurredAt: DateTime(2026, 12, 20, 12),
      note: 'Lunch',
    );
    await startApp(tester, db);

    await tapText(tester, 'Lunch');
    expect(find.text('Edit expense'), findsOneWidget);
    expect(find.text('25.000'), findsOneWidget);
    // Transfer is greyed out: tapping it changes nothing.
    await tapText(tester, 'Transfer');
    expect(find.text('Edit expense'), findsOneWidget);

    await tester.enterText(amountField(), '30000');
    await tester.tap(find.byKey(const ValueKey('account-chip')));
    await tester.pumpAndSettle();
    await pickInSheet(tester, 'BCA');
    await tapText(tester, 'Save');

    // The row, its day's total and the month's net.
    expect(find.text('-Rp 30.000'), findsNWidgets(3));
    expect(find.text('Food & Drinks · BCA'), findsOneWidget);
  });

  testWidgetsWithDb('editing a transfer keeps its fee', (tester, db) async {
    await TransferRepository(db).add(
      amount: 500000,
      fee: 2500,
      fromAccountId: await bcaAccountId(db),
      toAccountId: await cashAccountId(db),
      occurredAt: DateTime(2026, 12, 19, 10),
    );
    await startApp(tester, db);

    await tapText(tester, 'BCA → Cash');
    expect(find.text('Edit transfer'), findsOneWidget);
    expect(find.text('2.500'), findsOneWidget);
    await tester.enterText(amountField(), '600000');
    await tapText(tester, 'Save');

    expect(find.text('Rp 600.000'), findsOneWidget);
    expect(find.text('+ Rp 2.500 fee'), findsOneWidget);
  });

  testWidgetsWithDb('the date chip opens a calendar', (tester, db) async {
    await startApp(tester, db);
    await openNewEntry(tester);

    await tester.tap(find.byKey(const ValueKey('date-chip')));
    await tester.pumpAndSettle();
    await tapText(tester, '15');
    await tapText(tester, 'OK');
    expect(find.text('Tue, 15 Dec'), findsOneWidget);

    await tester.enterText(amountField(), '5000');
    await tapText(tester, 'Snacks');
    await tapText(tester, 'Save');
    expect(find.text('Tue, 15 Dec'), findsOneWidget); // The day header.
  });

  testWidgetsWithDb('an entry that no longer exists says so', (
    tester,
    db,
  ) async {
    await startApp(tester, db);
    final router = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    ).read(appRouterProvider);

    // `push` completes when the page closes, so don't wait for it here.
    unawaited(
      router.push(AppRoutes.editEntry(const EntryRef.transaction(999))),
    );
    await tester.pumpAndSettle();
    expect(find.text('This entry no longer exists.'), findsOneWidget);
  });

  group('delete', () {
    Finder trash() => find.byTooltip('Delete');

    testWidgetsWithDb('a new entry has nothing to delete', (tester, db) async {
      await startApp(tester, db);
      await openNewEntry(tester);
      expect(trash(), findsNothing);
    });

    testWidgetsWithDb('asks first; Cancel keeps the entry, Delete removes it', (
      tester,
      db,
    ) async {
      await TransactionRepository(db).add(
        amount: 25000,
        accountId: await cashAccountId(db),
        categoryId: await categoryId(db, 'Food & Drinks'),
        occurredAt: DateTime(2026, 12, 20, 12),
        note: 'Lunch',
      );
      await startApp(tester, db);
      await tapText(tester, 'Lunch');

      await tester.tap(trash());
      await tester.pumpAndSettle();
      expect(find.text('Delete this expense?'), findsOneWidget);
      expect(
        find.text(
          "Lunch, Rp 25.000 from Cash on 20 Dec. This can't be undone.",
        ),
        findsOneWidget,
      );
      await tapText(tester, 'Cancel');
      expect(find.text('Delete this expense?'), findsNothing);
      expect(find.text('Edit expense'), findsOneWidget);

      await tester.tap(trash());
      await tester.pumpAndSettle();
      // The sheet's red button (the trash button is an icon, not text).
      await tapText(tester, 'Delete');

      expect(find.byType(EntryFormScreen), findsNothing);
      expect(find.text('Lunch'), findsNothing);
      expect(find.text('A fresh month'), findsOneWidget);
    });

    testWidgetsWithDb('deleting a transfer removes its fee too', (
      tester,
      db,
    ) async {
      await TransferRepository(db).add(
        amount: 500000,
        fee: 2500,
        fromAccountId: await bcaAccountId(db),
        toAccountId: await cashAccountId(db),
        occurredAt: DateTime(2026, 12, 19, 10),
      );
      await startApp(tester, db);
      await tapText(tester, 'BCA → Cash');

      await tester.tap(trash());
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Its Rp 2.500 fee is deleted too.'),
        findsOneWidget,
      );
      await tapText(tester, 'Delete');

      expect(find.text('A fresh month'), findsOneWidget);
      // Spent is back to zero: the fee expense went with the transfer.
      expect(find.text('Rp 0'), findsNWidgets(3));
    });

    testWidgetsWithDb('warns when an account would go below Rp 0', (
      tester,
      db,
    ) async {
      final cash = await cashAccountId(db);
      // Cash: 10.000.000 + 500.000 from BCA − 10.200.000 spent = 300.000.
      await TransferRepository(db).add(
        amount: 500000,
        fromAccountId: await bcaAccountId(db),
        toAccountId: cash,
        occurredAt: DateTime(2026, 12, 19, 10),
      );
      await TransactionRepository(db).add(
        amount: 10200000,
        accountId: cash,
        categoryId: await categoryId(db, 'Food & Drinks'),
        occurredAt: DateTime(2026, 12, 20, 8),
      );
      await startApp(tester, db);
      await tapText(tester, 'BCA → Cash');

      await tester.tap(trash());
      await tester.pumpAndSettle();
      expect(find.text('Cash would go to -Rp 200.000'), findsOneWidget);
      // Still allowed.
      await tapText(tester, 'Delete');
      expect(find.text('BCA → Cash'), findsNothing);
    });
  });

  group('the balance rule', () {
    testWidgetsWithDb('an expense Cash can\'t cover is refused, and says why', (
      tester,
      db,
    ) async {
      await startApp(tester, db);
      await openNewEntry(tester);
      await tester.enterText(amountField(), '10300000');
      await tapText(tester, 'Snacks');
      await tapText(tester, 'Save');

      // D24: the message under the amount, and the snack bar.
      expect(
        inForm(find.text('Not enough in Cash: this would leave -Rp 300.000.')),
        findsOneWidget,
      );
      expect(
        find.text(
          'Cash only has Rp 10.000.000. Lower the amount or pick another '
          'account.',
        ),
        findsOneWidget,
      );
      expect(find.byType(EntryFormScreen), findsOneWidget);
      expect(await db.select(db.transactions).get(), isEmpty);

      // Changing the amount clears the message; then it saves.
      await tester.enterText(amountField(), '10000000');
      await tester.pump();
      expect(inForm(find.textContaining('Not enough in Cash')), findsNothing);
      await tapText(tester, 'Save');
      expect(find.byType(EntryFormScreen), findsNothing);
    });

    testWidgetsWithDb('a transfer counts its fee against the sender', (
      tester,
      db,
    ) async {
      await startApp(tester, db);
      await openNewEntry(tester);
      await tapText(tester, 'Transfer');
      await tester.enterText(amountField(), '10000000');
      await tester.enterText(find.byKey(const ValueKey('fee')), '2500');
      await tapText(tester, 'Save');
      expect(
        inForm(find.text('Not enough in Cash: this would leave -Rp 2.500.')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Cash only has Rp 10.000.000'),
        findsOneWidget,
      );
    });
  });
}
