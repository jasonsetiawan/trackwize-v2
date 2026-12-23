# M5a: Accounts

> **Status: in progress.** Questions answered (below); mockups approved by the owner (2026-12-23); the data layer and the screens are done; the phone smoke test is next.

**Goal:** the owner manages the accounts in the app (add, edit, reorder, archive) instead of relying on the seeded Cash and BCA (D21), can add a **credit card** account, and the M3 bug is fixed: only a credit account may go below Rp 0. M5 is split in two at the owner's request; categories and budgets follow in M5b (`m5b-categories-budgets`).

## Questions asked

1. Where accounts are managed: on Portfolio, a Settings screen, a fourth tab, or each where it's used. (The owner raised that categories in M5b and backup in M6 need a home too.)
2. The account form's fields, and whether the type can change later.
3. How a credit card's balance shows, and whether it counts in the total.
4. When a save is blocked: final balance, a day-by-day running balance, or strictly.
5. Whether deleting is blocked or only warned about.
6. Whether opening balance and type changes follow the same guard.
7. Archiving an account that still holds money.
8. Reordering accounts.

## Decided

The owner took every recommended option (2026-12-22):

1. **A Settings screen + shortcuts.** Settings is the one home for management: **Accounts** now, **Categories** in M5b, **Backup & export** in M6 (rows appear only when their phase builds them). It opens from a **gear in Portfolio's header**. Shortcuts lead to the same screens: tapping an account card on Portfolio opens its edit form, and Settings › Accounts has Add account and Archived (N).
2. **The account form** (add and edit, a full screen like the entry form): name, type (Cash, Bank, E-wallet, Credit card), opening balance, an icon grid (about 12) and colour swatches (about 10), with a preview badge at the top. A new account starts with its type's icon and colour (D21); changing the type swaps them too, unless the owner already picked others. The type can be changed later (see 6).
3. **Credit card:** the balance is what's owed, shown **negative** (−Rp 2.500.000), and it **lowers the total balance**. It never gets a slice in the share bar (D26). In the form its opening balance is entered as **"Amount owed"** (a positive number, stored negative). Spending on the card is an expense from it; **paying the bill is a transfer** from the bank to the card. No credit limit, statement or due dates.
4. **Blocking a save:** a save (add, edit, transfer amount + fee) is blocked when a non-credit account's **final balance** (the one Portfolio shows, entries dated in the future included) would go below Rp 0. An account already below Rp 0 (possible since M3) can still be edited as long as the change doesn't make it lower. The message follows D24: the snack bar plus a message under the amount, "Not enough in Cash: this would leave −Rp 25.000."
5. **Deleting is allowed, with a warning:** the delete sheet adds a line per non-credit account that would go below Rp 0 ("BCA would go to −Rp 1.250.000"), also for several entries deleted at once.
6. **Same guard on account edits:** a non-credit account's opening balance can't be negative, and lowering it so the balance would go below Rp 0 is blocked. Changing a credit card to another type is blocked while its balance is below Rp 0.
7. **Archiving at any balance, with a warning:** from the edit form. If the balance isn't Rp 0 the confirmation says so: "BCA still holds Rp 5.000. Archived accounts don't count in your total." An archived account leaves the pickers, Portfolio's grid and the total; its old entries still show its name. It can be restored from Archived (N). The last active account can't be archived.
8. **Reordering:** drag to reorder in Settings › Accounts (`ReorderableListView`). Portfolio and the pickers follow that order.

## Scope

- **In:**
  - a Settings screen (gear on Portfolio's header) with an Accounts row
  - Settings › Accounts: the list, drag to reorder, Add account, Archived (N) with restore
  - the account form (add and edit), with icon and colour pickers; Portfolio's cards open it
  - the `credit` account type (stored by name, so no migration; it gets its own label, default icon and colour)
  - the balance guard in `TransactionRepository`, `TransferRepository` and `AccountRepository`, checked inside the same SQL transaction as the write
  - the delete sheet's balance warning
- **Out:**
  - category management and budgets (M5b)
  - backup and export (M6)
  - schema changes (none needed: icon, colour, opening balance, `sortOrder` and `isArchived` already exist)
  - deleting accounts (never, D18), credit limits and due dates, a screen listing one account's transactions

## Tasks

- [x] Ask the open questions; record the answers under "Decided"
- [x] Mockups (HTML, on the existing canvas, page "M5a Accounts · Monochrome") light and dark: Portfolio with the gear; Settings; Settings › Accounts (list, reorder, archived); the account form (new, edit, credit card) with icon and colour pickers; the archive confirmation; the blocked save; the delete warning. Approved by the owner.
- [x] `AccountType.credit` with its label, default icon and colour; new icons in `app_icons.dart`; the form's icon and colour lists (`account_style.dart`)
- [x] `AccountRepository`: update (name, type, opening balance, icon, colour), reorder, archive and restore rules, with tests
- [x] Balance guard: plain-Dart rule (`balance_rule.dart`) + `BalanceGuard`, which reads every balance before and after the write in the same SQL transaction and throws (rolling back) on failure, for transactions, transfers (amount + fee) and account edits, with tests. Test databases now start Cash and BCA at Rp 10.000.000 (`openTestDatabase`), so older tests can still spend.
- [x] Delete preview (`EntryDeleter.shortfalls`): which accounts a delete would push below Rp 0, single and multi-delete, with tests
- [x] Settings screen + route + widget tests
- [x] Settings › Accounts (list, reorder, archived, restore) + widget tests
- [x] Account form screen + icon and colour pickers + widget tests
- [x] Portfolio: gear, tap a card to edit, the "owed on credit cards" line + widget tests
- [x] Entry form: blocked-save message (D24) + widget tests
- [x] Delete sheet: balance warning + widget tests
- [ ] Phone: smoke test on the Pixel 9 Pro
- [ ] Phone: the owner fine-tunes
- [ ] Decisions added to `docs/decisions.md`
- [ ] `CHANGELOG.md`, checklist ticked, roadmap row ✅

## When the phone is needed

Not for the mockups. Needed once the screens run, for the smoke test and fine-tuning, and to check the rule against the owner's real data (an account may already be below Rp 0).

## Test plan

- Unit tests for the balance rule in plain Dart: a non-credit account going below 0, an already negative account getting better or worse, credit accounts always allowed.
- Repository tests with an in-memory database: each blocked write leaves the database unchanged (the rollback), transfers with a fee, moving an entry to another account, opening balance and type changes, reorder, archive and restore rules.
- Widget tests through `ProviderContainer` overrides (the M3 pattern): Settings, the accounts list (reorder, archived), the account form (new, edit, credit, validation), Portfolio's gear and card tap, the blocked-save message, the delete sheet's warning, light and dark.
- `flutter analyze` 0 issues, `flutter test` passes, locally and in CI.
- Smoke test on the Pixel 9 Pro.

## Flutter concepts this phase will introduce

- Rolling back a drift `transaction` by throwing inside it (like returning `Err` from a closure wrapped in SQL `BEGIN … ROLLBACK`)
- Nested routes in `go_router` (Settings › Accounts › Edit) pushed above the tab bar
- An edit form pre-filled from a database row (asking before throwing away unsaved changes, with `PopScope`, was left out: the mockups don't have it)
- `ReorderableListView` and saving a new order in one write
- Selectable grids for the icon and colour pickers, with `Semantics(selected:)` for TalkBack
- Adding a value to an enhanced enum stored by name, and `switch` exhaustiveness making every place that uses it handle the new value
