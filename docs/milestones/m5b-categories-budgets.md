# M5b: Categories and budgets

> **Status: done** (2026-12-25). Mockups approved by the owner (2026-12-24); smoke-tested on the Pixel 9 Pro, where the owner found nothing to change; in review.

**Goal:** the owner manages categories in the app (add, rename, reorder, archive, icon and colour) instead of relying on the seeded list (M2), and can give any expense category an optional monthly budget. The report then answers product question 5: "Am I within budget for each category?" This is the second half of M5, after M5a (accounts).

## Questions asked

The owner took every recommended option (2026-12-24); each is restated under "Decided".

1. **Where budgets are set and where progress shows.** Recommended: a "Monthly budget" field on the category form (blank means no budget), and a **Budgets** card on the Tracker for the chosen month. Other options: a separate Settings › Budgets screen listing every category, or progress only on the category list.
2. **What a budget means over time.** Recommended: one amount per category that repeats every month. Changing it applies from the current month on, so past months keep the budget they had (the report never rewrites history). Unused money doesn't carry over. Other options: set a new budget each month, or one amount with no history (a change rewrites past months too).
3. **How progress looks.** Recommended: a bar per budgeted category ("Rp 450.000 of Rp 600.000"), in the monochrome look (D22). It turns red once over budget, with "Rp 50.000 over" (red means spent more, D28). In a month in progress, a thin "today" tick on each bar shows where even spending would be. Plus a total line across all budgeted categories.
4. **Archiving and deleting a category.** Recommended: archive only, never delete (like accounts, D18). An archived category leaves the pickers and the category list, but its entries keep it, and it still shows in the reports of months it was used. Its budget stops. It can be restored from Archived (N). The Fees category (`systemKey`, used by transfer fees, D16) can be renamed and recoloured but never archived.

## Decided

1. **Set on the form, shown on the Tracker.** The category form has a "Monthly budget" field (blank means no budget). The Tracker gets a **Budgets** card for the chosen month.
2. **A budget repeats, with history.** One amount per category, every month. A change applies from the current month on; past months keep theirs. No carry-over. Stored as rows of (category, amount, starting month); the budget for a month is the latest row starting on or before it. Clearing a budget is a row with no amount, so earlier months keep theirs.
3. **A bar per budgeted category, red when over, a today tick.** "Rp 450.000 of Rp 600.000"; red with "Rp 50.000 over" once over (D28). In a month in progress, a thin tick at today's share of the month. A total line across all budgeted categories.
4. **Archive only.** Like accounts (D18). Archived categories leave the pickers and the list, keep their entries, still show in past reports, and their budget stops. Restore from Archived (N). Fees can't be archived.

### Decided without asking (constraints)

- **A category's kind (expense or income) is fixed once created.** Each transaction copies its category's kind (M2), so switching kinds would silently turn past spending into income.
- **Budgets are for expense categories only.** The category form for an income category has no budget field.
- **Names stay unique across both kinds** (the `unique` constraint from M2), with the same message style as accounts (D24).
- **Reordering** works like accounts (M5a): drag in Settings › Categories, one list per kind, and the pickers follow that order.

## Scope

- **In:**
  - Settings › Categories: Expense and Income lists, drag to reorder, Add category, Archived (N) with restore
  - the category form (add and edit): name, kind (new only), icon and colour pickers, and the monthly budget for an expense category
  - schema v3: a `budgets` table with a hand-written migration and a frozen v2 schema test (D20)
  - budget progress for a month, as plain Dart with tests, and its place in the report (per question 1)
- **Out:**
  - deleting categories, merging two categories, moving entries between categories in bulk
  - subcategories, budgets on income, budget alerts or notifications (no background work)
  - weekly or yearly budgets, carrying unused money over
  - backup and export (M6)

## Tasks

- [x] Ask the open questions; record the answers under "Decided"
- [x] Mockups (HTML, on the existing canvas, page "M5b Categories · Monochrome") light and dark: Settings with the Categories row; Settings › Categories (both kinds, reorder, archived); the category form (new expense, edit with budget, income, archive, Fees); budget progress (in progress, finished, none). Approved by the owner, including the choices made without asking: the card right under the summary, over-budget rows first, 20 light colours and 24 icons, Fees can be budgeted.
- [x] Schema v3: `budgets` table, migration, frozen v2 schema in `test/core/db/schemas.dart`, upgrade test (and on-device)
- [x] `CategoryRepository`: update (name, icon, colour), reorder, archive and restore rules (Fees can't be archived), with tests
- [x] Budget repository: set, change and clear a budget (effective month), and read the budget that applies to a month, with tests
- [x] Budget progress (plain Dart): spent vs budget, over budget, the pace tick for a month in progress, the total, with tests
- [x] Settings row + Settings › Categories (lists, reorder, archived, restore) + widget tests
- [x] Category form screen (icon and colour pickers shared with the account form) + widget tests
- [x] Budget progress in the report + widget tests
- [x] Phone: smoke test on the Pixel 9 Pro (on-device database tests incl. v2 → v3, then the real app over the owner's data)
- [x] Phone: the owner fine-tunes (nothing to change: "all good for now")
- [x] Decisions added to `docs/decisions.md` (D34–D36)
- [x] `CHANGELOG.md`, checklist ticked, roadmap row ✅

## When the phone is needed

Not for the mockups. Needed once the screens run, for the smoke test and fine-tuning, and to check the v2 → v3 upgrade on the owner's real database (the on-device test in `integration_test/`, then the real app).

## Test plan

- Migration: a frozen v2 database upgrades to v3 and keeps every row; a fresh v3 install matches the generated schema.
- Unit tests in plain Dart for budget progress: no budget, under, exactly at, over, an empty month, a month in progress (the pace tick), the total.
- Repository tests with an in-memory database: category update, reorder, archive and restore rules, Fees can't be archived, duplicate names; setting, changing and clearing a budget, and which amount applies to a past, current or future month.
- Widget tests through `ProviderContainer` overrides (the M3 pattern): Settings › Categories (both kinds, reorder, archived), the category form (new, edit, income has no budget, validation), the budget progress card, light and dark.
- `flutter analyze` 0 issues, `flutter test` passes, locally and in CI.
- Smoke test on the Pixel 9 Pro.

## Flutter concepts this phase will introduce

- A drift schema change after release: a new table in a hand-written migration step (`m.createTable`), and testing it against a frozen copy of the old schema
- A query that picks "the latest row on or before a month" per category (a correlated subquery, or a window function, in drift)
- Sharing one widget between two forms (the icon and colour pickers) by moving it into `lib/core/widgets/`
- A two-pill switch between two lists (a small custom widget, matching the mockup, rather than `SegmentedButton`)
- Query parameters in `go_router` (`/settings/categories/new?kind=income`)
- `LayoutBuilder`, to place the bar's fill and today tick at a share of the width it's given
- `Semantics(excludeSemantics: true)`, so TalkBack reads a budget row as one sentence
- Nested drift transactions: the form saves the category and its budget together, or neither
