import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/app.dart';
import 'package:trackwize/core/db/app_database.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/budgets/data/budget_repository.dart';
import 'package:trackwize/features/categories/data/category_repository.dart';
import 'package:trackwize/features/categories/presentation/category_form_screen.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';

import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

// Settings › Categories and the category form, driven through the whole
// app: Portfolio's gear, Settings, the list, the form. "Now" is
// 20 December 2026 (testNow).

void main() {
  final dec = Month(2026, 12);

  Future<void> startApp(WidgetTester tester, AppDatabase db) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(412, 1700);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(overrides: testOverrides(db), child: const TrackwizeApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tab-Portfolio')));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder key(String k) => find.byKey(ValueKey(k));

  /// Portfolio › gear › Categories.
  Future<void> openCategories(WidgetTester tester) async {
    await tap(tester, find.byTooltip('Settings'));
    await tap(tester, key('settings-categories'));
  }

  Future<Category> byName(AppDatabase db, String name) async =>
      (await CategoryRepository(db).getById(await categoryId(db, name)))!;

  testWidgetsWithDb('Settings counts categories and budgets', (
    tester,
    db,
  ) async {
    await BudgetRepository(
      db,
    ).setBudget(await categoryId(db, 'Snacks'), 150000, from: dec);
    await startApp(tester, db);
    await tap(tester, find.byTooltip('Settings'));
    expect(find.text('12 expense · 5 income · 1 budget'), findsOneWidget);
  });

  testWidgetsWithDb('the list shows budgets, and switches to income', (
    tester,
    db,
  ) async {
    await BudgetRepository(
      db,
    ).setBudget(await categoryId(db, 'Snacks'), 150000, from: dec);
    await startApp(tester, db);
    await openCategories(tester);

    expect(find.text('Budget Rp 150.000 a month'), findsOneWidget);
    expect(find.text('No budget · used by transfer fees'), findsOneWidget);
    expect(find.text('Add expense category'), findsOneWidget);
    expect(find.text('Salary'), findsNothing);

    await tap(tester, key('kind-income'));
    expect(find.text('Salary'), findsOneWidget);
    expect(find.text('Snacks'), findsNothing);
    expect(find.text('Add income category'), findsOneWidget);
    expect(find.textContaining('Income has no budgets'), findsOneWidget);
  });

  testWidgetsWithDb('adds an expense category with a budget', (
    tester,
    db,
  ) async {
    await startApp(tester, db);
    await openCategories(tester);
    await tap(tester, key('add-category'));
    expect(find.text('New category'), findsOneWidget);

    await tester.enterText(key('category-name'), 'Coffee');
    await tap(tester, key('icon-coffee'));
    await tap(tester, key('color-Brown'));
    await tester.enterText(key('category-budget'), '300000');
    await tester.pump();
    expect(find.text('300.000'), findsOneWidget);
    await tap(tester, key('save-category'));

    expect(find.byType(CategoryFormScreen), findsNothing);
    expect(find.text('Coffee'), findsOneWidget);
    expect(find.text('Budget Rp 300.000 a month'), findsOneWidget);
    final coffee = await byName(db, 'Coffee');
    expect(
      (coffee.kind, coffee.iconKey, coffee.colorValue),
      (CategoryKind.expense, 'coffee', 0xFFA1887F),
    );
    expect(await BudgetRepository(db).amountFor(coffee.id, dec), 300000);
  });

  testWidgetsWithDb('a new income category has no budget field', (
    tester,
    db,
  ) async {
    await startApp(tester, db);
    await openCategories(tester);
    await tap(tester, key('add-category'));
    expect(key('category-budget'), findsOneWidget);

    await tap(tester, key('kind-income'));
    expect(key('category-budget'), findsNothing);
    await tester.enterText(key('category-name'), 'Freelance');
    await tap(tester, key('save-category'));

    final freelance = await byName(db, 'Freelance');
    expect(freelance.kind, CategoryKind.income);
    expect(await db.select(db.budgets).get(), isEmpty);
  });

  testWidgetsWithDb('editing: the type is locked; the budget changes from '
      'this month', (tester, db) async {
    final food = await categoryId(db, 'Food & Drinks');
    await BudgetRepository(db).setBudget(food, 800000, from: Month(2026, 10));
    await startApp(tester, db);
    await openCategories(tester);
    await tap(tester, find.text('Food & Drinks'));

    expect(find.text('Edit category'), findsOneWidget);
    expect(key('locked-kind'), findsOneWidget);
    expect(key('kind-income'), findsNothing);
    expect(find.text('800.000'), findsOneWidget);
    expect(
      find.textContaining('A change counts from December 2026'),
      findsOneWidget,
    );

    await tester.enterText(key('category-budget'), '1000000');
    await tester.enterText(key('category-name'), 'Food');
    await tap(tester, key('save-category'));

    final budgets = BudgetRepository(db);
    expect(await budgets.amountFor(food, Month(2026, 11)), 800000);
    expect(await budgets.amountFor(food, dec), 1000000);
    expect((await CategoryRepository(db).getById(food))!.name, 'Food');
  });

  testWidgetsWithDb('clearing the budget ends it', (tester, db) async {
    final snacks = await categoryId(db, 'Snacks');
    await BudgetRepository(db).setBudget(snacks, 150000, from: dec);
    await startApp(tester, db);
    await openCategories(tester);
    await tap(tester, find.text('Snacks'));
    await tester.enterText(key('category-budget'), '');
    await tap(tester, key('save-category'));
    expect(await BudgetRepository(db).amountFor(snacks, dec), isNull);
  });

  testWidgetsWithDb('a taken name is refused under the field', (
    tester,
    db,
  ) async {
    await startApp(tester, db);
    await openCategories(tester);
    await tap(tester, key('add-category'));
    await tester.enterText(key('category-name'), 'Salary');
    await tap(tester, key('save-category'));
    expect(
      find.text('You already have a category named "Salary".'),
      findsWidgets,
    );
    expect(find.byType(CategoryFormScreen), findsOneWidget);
  });

  testWidgetsWithDb('Fees has no archive button, and says why', (
    tester,
    db,
  ) async {
    await startApp(tester, db);
    await openCategories(tester);
    await tap(tester, find.text('Fees'));
    expect(key('archive-category'), findsNothing);
    expect(find.textContaining('but not archived'), findsOneWidget);
  });

  testWidgetsWithDb('archiving warns, then hides it; Restore brings it back', (
    tester,
    db,
  ) async {
    final snacks = await categoryId(db, 'Snacks');
    await BudgetRepository(db).setBudget(snacks, 150000, from: dec);
    await TransactionRepository(db).add(
      amount: 18000,
      accountId: await cashAccountId(db),
      categoryId: snacks,
      occurredAt: DateTime(2026, 12, 18),
    );
    await startApp(tester, db);
    await openCategories(tester);
    await tap(tester, find.text('Snacks'));
    await tap(tester, key('archive-category'));

    expect(find.text('Archive Snacks?'), findsOneWidget);
    expect(
      find.textContaining('its Rp 150.000 budget stops. Its 1 entry keeps it'),
      findsOneWidget,
    );
    await tap(tester, find.widgetWithText(FilledButton, 'Archive'));

    expect(find.byType(CategoryFormScreen), findsNothing);
    expect(find.text('Snacks'), findsNothing);
    expect(await BudgetRepository(db).amountFor(snacks, dec), isNull);

    await tap(tester, key('archived-toggle'));
    expect(find.text('Snacks'), findsOneWidget);
    await tap(tester, key('restore-$snacks'));
    expect(key('archived-toggle'), findsNothing);
    expect((await CategoryRepository(db).getById(snacks))!.isArchived, isFalse);
  });

  testWidgetsWithDb('dragging ≡ saves the new order', (tester, db) async {
    await startApp(tester, db);
    await openCategories(tester);
    final snacks = await categoryId(db, 'Snacks');
    // Food & Drinks is first; Snacks (rows 64 + 8 high) moves above it, in
    // small steps with a frame after each, like a real finger.
    final drag = await tester.startGesture(
      tester.getCenter(key('drag-$snacks')),
    );
    for (var i = 0; i < 10; i++) {
      await drag.moveBy(const Offset(0, -10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await drag.up();
    await tester.pumpAndSettle();

    // A one-off read: a live `watch` stream would wait on the test's fake
    // timers.
    final order = await (db.select(
      db.categories,
    )..where((c) => c.kind.equalsValue(CategoryKind.expense))).get();
    order.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    expect(order.take(2).map((c) => c.name), ['Snacks', 'Food & Drinks']);
  });
}
