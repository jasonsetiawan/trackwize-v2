import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/core/db/database_provider.dart';
import 'package:trackwize/core/time/month.dart';
import 'package:trackwize/features/report/data/report_repository.dart';
import 'package:trackwize/features/transactions/data/transaction_repository.dart';

import '../../helpers/test_database.dart';

void main() {
  test('repositories reached through providers share the overridden '
      'database', () async {
    final db = openTestDatabase();
    // Flutter (Riverpod): a ProviderContainer is what ProviderScope holds
    // inside a running app. In a plain test we create one directly and
    // override the database provider, so every repository built on top of
    // it uses the in-memory database instead of a file on the phone.
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });

    // `read` gets a provider's value once, without subscribing to it.
    final transactions = container.read(transactionRepositoryProvider);
    final report = container.read(reportRepositoryProvider);

    await transactions.add(
      amount: 15000,
      accountId: await cashAccountId(db),
      categoryId: await categoryId(db, 'Snacks'),
      occurredAt: DateTime(2026, 12, 9),
    );

    final summary = await report.watchSummary(Month(2026, 12)).first;
    expect(summary.expense, 15000);
  });
}
