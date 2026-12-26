# Project journal

Where the project stands, newest entry first. **Updated only when Jason asks** (`/update-journal`). A new session should read the top entry first.

---

## 2026-12-26: Session 6, M5b categories and budgets merged; ready for M6

**Where we are:** M5b (PR #9) is rebase-merged into `develop` (4 commits), and its branch is deleted locally and on GitHub. M5 is complete. No phase branch is open: next is M6 (backup and export, then the v2.0.0 release), which starts with `start-phase`. The roadmap's **Current phase** line still says M5b is in review; M6's first commit fixes it.

**Done:**
- M5b plan, then mockups on the canvas (page "M5b Categories · Monochrome", https://claude.ai/artifact/2KnWG7TJnbwLyzeTSkLfoy#page-m5b), approved by the owner as drawn.
- Schema v3: a `budgets` table (category, `from_month` as `YYYYMM`, nullable amount). The upgrade is tested against a frozen v2 schema, on the phone (`integration_test/`), and on the owner's real database.
- Settings › Categories: Expense / Income lists, drag to reorder, Add, Archived (N) with Restore. The category form: name, kind (fixed once saved), 24 icons, 20 light colours, and a monthly budget for expense categories. Fees can't be archived.
- Tracker: a Budgets card under the summary (a bar per category, red when over, over-budget first, a total, a today tick in the month in progress).
- Refactor: the account form's pickers moved to `lib/core/widgets/form_parts.dart`, shared by both forms.
- 360 tests. Smoke-tested on the Pixel 9 Pro; the owner had nothing to fine-tune.
- Lessons for tests: a `ReorderableListView` drag needs small `moveBy` steps with a frame after each, and widget tests should read the database once (`.get()`), not through a `watch` stream. Narrow layouts during the month-switch animation can overflow, so long rows need `Expanded` with an ellipsis.

**Decisions:**
- D34: budgets repeat monthly with history (the latest row on or before the month; no amount ends it); expense only, Fees included.
- D35: categories are archived, never deleted; the kind is fixed; archiving ends the budget; Fees can't be archived; 20 light colours, 24 icons.
- D36: the Budgets card sits under the summary, over-budget first, with a today tick.

**Next steps:**
1. Start M6 with `start-phase` (branch `milestone/m6-backup-export`). This journal entry is uncommitted on `develop` and goes into M6's first commit.
2. Write the M6 plan with open questions: CSV export columns, the JSON backup format and versioning (it must carry the schema version, now 3), where files are saved (Android's share sheet or the file picker), and restore (replace everything vs merge, with a confirmation). Then mockups for Settings › Backup & export (D29).
3. After M6: M1 (release pipeline, final package ID D13), then the v2.0.0 release (`develop` → `main`).

**Open questions:**
- Unsaved-changes prompt when leaving a form: still left out (not in the mockups of M5a or M5b).
- Whether to replace the owner's name with "the owner" in older docs, `CLAUDE.md`, skills and older journal entries (from session 2, still open).
- Final package ID (D13), due in M1. Changing it means a fresh install, so a backup from M6 is how the owner's data moves across.

---

## 2026-12-24: Session 5, M5a accounts merged; ready for M5b

**Where we are:** M5a (PR #8) is rebase-merged into `develop` (7 commits), and its branch is deleted locally and on GitHub. CI on `develop` is green. No phase branch is open: next is M5b (categories and budgets), which starts with `start-phase`. The roadmap's **Current phase** line still says M5a is in review; M5b's first commit fixes it.

**Done:**
- M5 split in two: M5a (accounts, the credit type, the balance fix) and M5b (categories, budgets). Roadmap reshuffled: assets became M7b (after OCR), AI entry with Gemini is M8, notification capture is M9.
- Settings screen (gear on Portfolio) with Accounts: add, edit, reorder, archive, opening balance, icon and colour. Portfolio cards open each account's form.
- New account types: **credit** (balance is what's owed, may go negative) and **receivable** (money owed to you, handshake icon). Stored by name, no migration.
- Balance rule: `BalanceGuard` runs inside the save transaction, so an add, edit or transfer (amount + fee) that would push a non-credit account below Rp 0 is refused with a message. Deleting is never blocked; the delete sheet warns ("Cash would go to −Rp 25.000").
- Fine-tuning after the owner tried it on the phone: the opening balance is locked when editing (tap Change, then confirm); a swap button on transfers, and picking the other side's account swaps them (no same-account transfers); 20 curated colours instead of a free picker.
- Settings › Appearance › Dark mode: a squash-animated switch (spring physics, instant when the phone turns animations off). The choice is saved with `shared_preferences`, loaded before `runApp`. A fresh install follows the phone until the switch is used.
- 305 tests. Smoke-tested on the Pixel 9 Pro.

**Decisions:**
- D29: Settings is the home for managing the app's lists (Accounts now, Categories in M5b, Backup & export in M6).
- D30: credit and receivable types; paying a card or being repaid is a transfer.
- D31: the balance rule and where the guard runs.
- D32: the M5a fine-tuning (opening-balance lock, transfer swap, 20 colours).
- D33: a Dark mode switch only (no System option in the UI), saved with `shared_preferences`. D22 is annotated.

**Next steps:**
1. Start M5b with `start-phase` (branch `milestone/m5b-categories-budgets`). This journal entry is uncommitted on `develop` and goes into M5b's first commit.
2. Write the M5b plan with open questions, then mockups (category list and form, budget setup, budget progress) for the owner to approve before any code.
3. Technical notes: budgets need a new table, so schema v3 with a hand-written migration and a frozen v2 schema test (D20). Reuse M5a's patterns: the Settings row, the icon and colour pickers, the archive flow, D24 errors, D25 sheets.

**Open questions:**
- M5b design questions (to be written by `start-phase`): where budget progress shows (Tracker, a Settings screen, or both), whether a budget carries over, and what happens to a category's entries when it's archived.
- Unsaved-changes prompt when leaving a form: left out of M5a (not in the mockups).
- Whether to replace the owner's name with "the owner" in older docs, `CLAUDE.md`, skills and older journal entries (from session 2, still open).
- Final package ID (D13), due in M1.

---

## 2026-12-22: Session 4, M4 monthly report merged; ready for M5

**Where we are:** M4 (PR #7) is merged into `develop` (5 commits), and its branch is deleted. CI on `develop` is green. No phase branch is open: next is M5 (accounts, categories, budgets, the credit account type and the negative balance fix), which starts with `start-phase`. The roadmap's **Current phase** line still says M4 is in review; M5's first commit fixes it.

**Done:**
- M4 plan and mockups (canvas page "M4 Tracker · Monochrome", https://claude.ai/artifact/2KnWG7TJnbwLyzeTSkLfoy#page-m4), approved after the owner's changes: only the top 5 categories with an expandable "N more" row, daily bars true to scale with no clipping, white bars (black in light mode).
- Tracker tab: shared month switcher and summary card, a category donut with the top 5 and "N more", a daily spending bar chart (tap a bar for the day; future days dashed), and a comparison with last month (top 3 ups and downs, Show all).
- A month in progress is compared with the same days of last month (`ComparisonWindow`; the repository's `watchChanges` replaces `watchChangesFromPreviousMonth`).
- Refactor: percent rounding shared as `wholePercents`/`formatPercent` in `lib/core/formatting/percent.dart`; the month bar is now the public `MonthBar` widget. The unused `ComingSoon` widget is deleted. `fl_chart` 1.3.2 added.
- 227 tests. Smoke-tested on the Pixel 9 Pro with real data.
- Bug found by the owner in M3: a non-credit account's balance can go below Rp 0. Planned for M5, not fixed yet.

**Decisions:**
- D27: the Tracker design (donut + top 5 list, bars per day, white/black bars).
- D28: a month in progress is compared with the same days of last month; red means spent more.
- Negative balance rule (in the roadmap's M5 row): only a credit account may go below Rp 0. Saving a transaction that would make another account negative is blocked. Deleting one is allowed, but the delete sheet warns first (for example "Cash would go to −Rp 25.000").

**Next steps:**
1. Start M5 with `start-phase`. This journal entry is uncommitted on `develop` and goes into M5's first commit. Consider splitting M5 in two (for example accounts + credit type + balance fix, then categories + budgets), since it's about twice M3's size.
2. Write the M5 plan with open questions, then mockups for the owner to approve before any code.
3. Technical notes: `AccountType` is stored by name, so adding `credit` needs no migration (it does need a default icon and colour). Budgets need a new table: schema v3 with a hand-written migration and a frozen v2 schema test (D20). Opening balances and account icon/colour already exist.

**Open questions:**
- M5 design questions (to be written by `start-phase`), including whether to split M5.
- Whether to replace the owner's name with "the owner" in older docs, `CLAUDE.md`, skills and older journal entries (from session 2, still open).
- Final package ID (D13), due in M1.

---

## 2026-12-22: Session 3, M3 transactions UI merged; ready for M4

**Where we are:** M3 (PR #6) is merged into `develop` (rebase-merged, 21 commits), and its branch is deleted. Dependabot PRs #2–#4 (CI action bumps) are merged too, and CI on `develop` is green with all of them. No phase branch is open: next is M4 (monthly report), which starts with `start-phase`.

**Done:**
- Design: six M3 questions answered; five palettes mocked up; the owner chose Option 4 "Monochrome", light and dark (D22). Mockups, including later additions, are on the canvas https://claude.ai/artifact/2KnWG7TJnbwLyzeTSkLfoy (pages "Option 4 · Monochrome", "M3 additions", "M3 fine-tuning").
- Schema v2: account icon and colour, BCA seeded beside Cash, upgrade tested against a frozen v1 database (D20, D21). First on-device database test passed on the Pixel 9 Pro (`integration_test/`).
- Theme with Inter bundled; a test checks text contrast ≥ 4.5:1.
- `go_router` shell: floating tab bar (Transactions, Tracker placeholder, Portfolio) and a + button.
- Transactions screen: month switcher (‹ › plus a month picker on the title), a compact summary card, day cards with sticky headers.
- Add/edit form for expense, income and transfer with fee; delete from the form; long-press to select several and delete them at once (all or nothing).
- Clearer form errors: a red-tinted snack bar naming what's missing, plus an icon message under each field.
- Portfolio: total balance, a share bar in account colours, a card per account.
- Fixes found by tests or on the phone: sheets hidden under the tab bar (now on the root navigator); TalkBack couldn't switch tabs; the share bar never drew (zero height).
- 204 tests. Every screen was smoke-tested on the Pixel 9 Pro (a profile build is installed there).

**Decisions:**
- D20–D22: hand-written migrations with frozen schemas; account icon and colour, no logos; the Monochrome look.
- D23: M3 grew after the owner tried it (select to delete, clearer errors, smaller card, month picker, coloured bar), each mocked up and approved first.
- D24: form errors are a snack bar plus field messages; snack bars are rounded and tinted red.
- D25: sheets open on the root navigator; anything using `excludeSemantics` carries its own tap.
- D26: the share bar uses account colours; only accounts holding money get a slice; percents add up to 100.
- Workflow: for fine-tuning, the owner wants a mockup first, then code. Several commits can be proposed together for one approval.

**Next steps:**
1. Start M4 with `start-phase` (branch `milestone/m4-monthly-report`). This journal entry is uncommitted on `develop` and goes into M4's first commit.
2. Write the M4 plan with open questions, then mockups of the Tracker report for the owner to approve before any code.
3. Build M4 on the existing tested queries in `lib/features/report/` (`watchSummary`, `watchSpendingByCategory`, `watchDailySpending`, `watchChangesFromPreviousMonth`). Add `fl_chart` then. Reuse the month picker and the header card style.

**Open questions:**
- M4 design questions (to be written by `start-phase`).
- Whether to replace the owner's name with "the owner" in older docs, `CLAUDE.md`, skills and older journal entries (from session 2, still open).
- Final package ID (D13), due in M1.

---

## 2026-12-20: Session 2, M2 data layer merged; M3 waiting on design questions

**Where we are:** M0 (PR #1) and M2 (PR #5) are merged into `develop`. M3 has started on the local branch `milestone/m3-transactions-ui` (not pushed). Its only commit is the plan with six open design questions. M1 (release pipeline) is moved to just before the v2.0.0 release, at the owner's request.

**Done:**
- M2 data layer, 8 commits, CI green, rebase-merged:
  - drift schema v1: `accounts`, `categories`, `transactions` (with `source` and `rawPayload`), `transfers`
  - seeded categories: Food & Drinks, Snacks, Groceries, Transport, Housing, Bills, Entertainment, Family, Self, Utilities, Fees, Other; income: Salary, Bonus, Interest, Gift, Other Income. One Cash account.
  - repositories with validation; a transfer fee is a linked Fees expense kept in sync in one SQL transaction
  - live account balances, and monthly report queries (summary, by category, daily, change from last month)
  - `formatRupiah`, `Month`, Riverpod providers, `ProviderScope`; 54 tests
- CI runs `dart run build_runner build`; `*.g.dart` files are gitignored. After cloning or pulling a schema change, run it once locally.
- Explainer artifacts: system diagram (https://claude.ai/artifact/59PTPQ1ZMCtkZo2J5Pq1YR) and an interactive data-flow walkthrough (https://claude.ai/artifact/WJxEcdB1Q9UgVz4LwXXGo4).
- M3 plan written: `docs/milestones/m3-transactions-ui.md`.

**Decisions:**
- D16: accounts and transfers in schema v1; a transfer fee is a linked Fees expense (found by `systemKey`).
- D17: calendar months in local time, half-open range; daily grouping in Dart.
- D18: a transaction's kind is copied from its category; accounts and categories are archived, never deleted.
- D19: generated code is not committed; CI generates it.
- Monthly bank admin fees and tax on interest go into the same Fees category, logged by hand.
- Device smoke test skipped for M2 (no screen opens the database yet); M3 does the first on-device check.
- Backend stays in Dart inside the app: no server, no Rust or Python (D2).
- Docs and commit messages never use the owner's name: write "the owner".

**Next steps:**
1. Ask the owner the six open questions in `docs/milestones/m3-transactions-ui.md` (one message, with defaults). Record the answers under "Decided".
2. Make HTML mockups of each M3 screen and state; no UI code until the owner approves.
3. Build M3; the phone is needed once the first screen runs.

**Open questions:**
- The six M3 design questions (see the M3 plan).
- Whether to replace the owner's name with "the owner" in older docs, `CLAUDE.md`, skills and older journal entries (57 mentions in 12 files).
- Dependabot PRs #2–#4 (GitHub Actions bumps) are open for the owner to merge or close.
- Final package ID (D13), due in M1.

---

## 2026-12-19: Session 1, planning and M0 bootstrap

**Where we are:** M0 (bootstrap) is built locally and verified:
- `flutter analyze` is clean and the tests pass.
- The app launches on the Pixel.

**Nothing is committed or pushed yet.** The commit messages are waiting for Jason's approval.

**Done this session:**
- Planned the app and the agentic workflow. Decisions D1–D13 are in `docs/decisions.md`.
- Dev environment ready:
  - `gh` installed and logged in as `jasonsetiawan`
  - Android licenses accepted
  - `C:\Android\platform-tools` added to PATH
  - Pixel 9 Pro connected over adb
- Created the private GitHub repo `jasonsetiawan/trackwize-v2`, with auto-delete of merged branches on. Local git is initialised with the `origin` remote. No commits yet.
- Scaffolded the Flutter Android app (placeholder package `com.jasonsetiawan.trackwize`).
- App shell: `TrackwizeApp`, `AppTheme`, `HomeScreen` and a widget test.
- Claude Code setup:
  - CLAUDE.md
  - `.claude/rules/flutter.md`
  - skills: `start-phase`, `propose-commit`, `open-pr`, `after-merge`, `update-journal`
  - the `dart format` hook, pipe-tested and working
  - `.mcp.json` with the Dart MCP server
- CI workflow, Dependabot, PR template.
- Big-picture docs: product, roadmap, decisions, workflow, this journal, CHANGELOG.
- Slimmed CLAUDE.md: details moved to `docs/workflow.md`, Flutter conventions to `.claude/rules/flutter.md` (loaded only for `lib/` and `test/`), steps kept in the skills.

**Agreed workflow:** phase → branch → code → Jason reviews the commit message → push → PR → Jason merges → prune merged branches.

**Next steps, in order:**
1. Jason approves the commit messages.
2. Commit `README.md` to `main` (bootstrap: the only direct push to `main`). Create and push `develop`, and set it as the GitHub default branch.
3. Write `.claude/settings.json` (permissions and the hook). It's written only after step 2, so its deny rules don't block the bootstrap pushes.
4. Create `milestone/m0-bootstrap` and make 4 commits:
   - scaffold
   - Claude setup
   - CI
   - docs
5. Open PR #1 into `develop` and get CI green. Jason merges. Run `after-merge`.
6. Then M1 (release pipeline). Before that, Jason creates the signing keystore, and decides the final package ID (D13).

**Open questions:**
- Final package ID (D13), due in M1.
- App language: English for now. Indonesian localisation later?
