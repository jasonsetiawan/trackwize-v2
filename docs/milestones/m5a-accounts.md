# M5a: Accounts

> **Status: done** (2026-12-24). Mockups approved by the owner (2026-12-23); smoke-tested and fine-tuned on the Pixel 9 Pro; in review.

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
9. **Receivable** (added by the owner on 2026-12-23, after the mockups were approved): a fifth type for money someone owes you. Lending is a transfer into it; being paid back is a transfer out; a loan never repaid is an expense from it. It counts in the total and, like every non-credit type, can't go below Rp 0. The form's field is "Owed to you". Its icon (a handshake) replaces Star in the icon grid, and its colour is Teal. The type pills become five (two per row, the last one half width). What you owe someone else is a payable and works like the credit card.
10. **Fine-tuning after the first smoke test** (the owner, 2026-12-24; described in words, not mocked up, as each is a small change to an approved screen):
    - **Swap on transfers:** a round ⇅ button over the gap between the From and To cards reverses the transfer; the amount and fee stay.
    - **No same-account transfers in the form:** picking for one side the account the other side has swaps the two (From Cash, To BCA, then To = Cash gives BCA → Cash). The repository still refuses the same account twice.
    - **The opening balance is locked when editing:** a slip of the finger on Portfolio's card could quietly rewrite every balance. The field is read-only with a 🔒 Change button; tapping either asks first ("Cash shows Rp 1.200.000 now. Changing the opening balance moves that, and every balance since…"). A new account's field isn't locked.
    - **20 curated colours instead of a free picker:** a free picker would allow pale colours that hide the white badge icon, and near-duplicates. Each colour passes a contrast test (≥ 3:1 against white, WCAG's level for icons). Amber failed it (1.9:1) and became Gold. Colours are stored as full ARGB, so a free picker could come later without a migration.
    - **Dark mode in Settings:** an Appearance section with a Dark mode row and a squash switch (the owner's pick, after a web "squash toggle": the thumb springs across, stretching and flattening as it moves, and widens while held; instant with "Remove animations"). The whole row toggles. A switch has two states, so there's no System choice: the owner took "Dark mode switch only" over a "Match phone" switch or a three-way pill. Until it's first flipped, a fresh install follows the phone; once flipped, the choice is fixed. This changes D22, where the theme always followed the phone. It's kept with `shared_preferences` (a new package, chosen by the owner over a settings table in the database): it's a phone preference rather than money data, needs no schema change, and stays out of M6's backup. It's loaded before the first frame, so a dark choice doesn't flash light.

## Scope

- **In:**
  - a Settings screen (gear on Portfolio's header) with an Accounts row
  - Settings › Accounts: the list, drag to reorder, Add account, Archived (N) with restore
  - the account form (add and edit), with icon and colour pickers; Portfolio's cards open it
  - the `credit` and `receivable` account types (stored by name, so no migration; each gets its own label, default icon and colour)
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
- [x] Phone: first smoke test on the Pixel 9 Pro
- [x] Phone: the owner fine-tunes
  - [x] Transfer swap button, and picking the other side's account swaps them, + tests
  - [x] Opening balance locked behind Change when editing, + tests
  - [x] 20 curated colours with a contrast test
  - [x] Dark mode squash switch in Settings, saved with `shared_preferences`, + tests
  - [x] Phone check of the fine-tuning (the owner, 2026-12-24: all good)
- [x] Decisions added to `docs/decisions.md` (D29–D33)
- [x] `CHANGELOG.md`, checklist ticked, roadmap row ✅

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
- Loading something async in `main` before `runApp` (`WidgetsFlutterBinding.ensureInitialized`) and handing it in with a provider override; a custom animated widget: an `AnimationController.unbounded` driven by a `SpringSimulation`, reading its velocity each frame for the squash, with `TweenAnimationBuilder` for the press
- Adding a value to an enhanced enum stored by name, and `switch` exhaustiveness making every place that uses it handle the new value
