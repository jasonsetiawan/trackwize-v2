# M2: Data layer

**Goal:** a tested local database and repository layer that can answer every question the monthly report asks (see [product.md](../product.md)), with no UI yet. M3 (transactions UI) and M4 (report) build on top of it.

## Scope

- **In:**
  - `drift` database (`AppDatabase`), schema v1: `accounts`, `categories`, `transactions`, `transfers`
  - `transactions` carry `source` (`manual | ocr | notification`) and nullable `rawPayload` from v1 (D5)
  - default categories and one default account (Cash) seeded on first open
  - repositories: `AccountRepository`, `CategoryRepository`, `TransactionRepository`, `TransferRepository` (CRUD + watch streams)
  - account balances: opening balance + income − expenses ± transfers
  - monthly aggregation queries: income/expense/net totals, spending by category (amount and %), daily totals, month-over-month comparison by category. Months are calendar months (1st to end of month, local time). Transfers are never counted as income or spending.
  - shared money formatter in `lib/core/formatting/` (`Rp 1.250.000`, `intl`, `id_ID`)
  - Riverpod providers for the database and repositories (hand-written, D6), and `ProviderScope` in `main.dart`
  - `build_runner` codegen; generated `*.g.dart` gitignored and generated in CI
- **Out:**
  - any screen or UI change (M3, M4)
  - account and category management screens, and budgets (M5). Budgets get their own table and migration then.
  - per-account filters in the report (later, if wanted)
  - backup/export (M6)

## Schema v1 (draft)

- **accounts:** `id`, `name` (unique), `type` (`cash | bank | ewallet`), `openingBalance` (int rupiah, may be 0), `sortOrder`, `isArchived`, `createdAt`
- **categories:** `id`, `name` (unique), `kind` (`expense | income`), `iconKey` (string, mapped to an icon in M3), `colorValue` (int ARGB), `sortOrder`, `isArchived`, `createdAt`
- **transactions:** `id`, `amount` (int rupiah, > 0; the direction comes from `kind`), `kind` (`expense | income`, must match the category), `accountId` (FK), `categoryId` (FK), `occurredAt` (local date-time), `note` (nullable), `source`, `rawPayload` (nullable), `createdAt`, `updatedAt`
- **transfers:** `id`, `amount` (> 0), `fee` (≥ 0, default 0), `fromAccountId`, `toAccountId` (must differ), `feeTransactionId` (nullable FK to `transactions`), `occurredAt`, `note` (nullable), `createdAt`, `updatedAt`.
  - A fee > 0 creates a linked **expense** transaction (category **Fees**, from-account, same date) inside the same DB transaction. So the fee lowers the from-account's balance and total wealth, and the report counts it as spending.
  - Editing or deleting the transfer updates or removes its fee transaction in the same DB transaction, so they can't drift apart.
  - Example: send Rp 1.000.000 from bank to GoPay with a Rp 2.500 fee. Bank −1.002.500, GoPay +1.000.000, spending +2.500 (Fees).
- Foreign keys restrict delete: accounts and categories are archived, not deleted.
- Indexes on `transactions(occurredAt)`, `transactions(categoryId)`, `transactions(accountId)`, `transfers(occurredAt)`.

## Default data

- **Expense categories:** Food & Drinks, Snacks, Groceries, Transport, Housing (rent), Bills, Entertainment, Family, Self (toiletries, skincare), Utilities (tissue, household needs), Fees (transfer fees, monthly bank admin fees, tax on interest; used automatically for transfer fees), Other
- **Income categories:** Salary, Bonus, Interest, Gift, Other Income
- **Account:** Cash (opening balance 0)

## Tasks

- [ ] Add `drift`, `drift_flutter`, `flutter_riverpod`, `intl`, `path_provider` and dev deps `drift_dev`, `build_runner`
- [ ] Gitignore `*.g.dart`; CI runs `dart run build_runner build -d` before analyze/test
- [ ] Money formatter + tests (`lib/core/formatting/`)
- [ ] Tables, enums and `AppDatabase` with schema version 1 and a migration strategy (`lib/core/db/`)
- [ ] Seed default categories and the Cash account on create + test
- [ ] `AccountRepository` (incl. balances) + tests
- [ ] `CategoryRepository` + tests
- [ ] `TransactionRepository` (add, update, delete, get, watch by month) + validation (amount > 0, kind matches category) + tests
- [ ] `TransferRepository` + validation (amount > 0, fee ≥ 0, different accounts) + linked fee transaction on add/edit/delete + tests
- [ ] Report queries (`lib/features/report/data/`) and domain models (`MonthlySummary`, `CategorySpending`, `DailyTotal`, `CategoryChange`) + tests, including month boundaries and empty months
- [ ] Riverpod providers + `ProviderScope`; app test still passes
- [ ] Decisions added to `docs/decisions.md` (accounts and transfers in schema v1; calendar months in local time; generated code not committed)
- [ ] `docs/product.md` updated: accounts are part of the MVP
- [ ] `CHANGELOG.md`, checklist ticked, roadmap row ✅

## Test plan

- Unit tests against an in-memory drift database (`NativeDatabase.memory()`), one fresh DB per test.
- Report queries tested with fixed fixtures: transactions on the first and last moment of a month, an empty month, a month with income only, categories with no spending, month-over-month changes up and down, and transfers that must not change the totals.
- Balance tests: opening balance, income, expenses, transfers in and out, transfer fees (from-account loses amount + fee, fee shows as Fees spending), editing a fee from 0 → >0 → 0, deleting a transfer with a fee, archived accounts.
- Formatter tests: 0, thousands, millions, negative.
- `flutter analyze` 0 issues, `flutter test` passes, locally and in CI.
- Device smoke test: the app still launches and the database opens on the Pixel (no visible change). If the phone isn't available, the PR says so.

## Flutter concepts introduced

- `pubspec.yaml` dependencies vs dev dependencies, `build_runner` code generation, `part` files
- Drift: tables as Dart classes, type converters/enums, `select`/`insert`/`update`, `Future` vs `Stream` (`watch`), `GROUP BY` aggregates, migrations, in-memory test databases
- `async`/`await`, `Future`, `Stream`
- Riverpod: `ProviderScope`, `Provider`, `ref.watch`/`ref.read`, `ref.onDispose`, overriding providers in tests
- Unit tests with `test`/`group`/`setUp`/`tearDown`
