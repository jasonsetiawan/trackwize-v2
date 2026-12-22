# M4: Monthly report

> **Status: done, in review.** Everything below is built, tested and smoke-tested on the Pixel 9 Pro.
> Mockups: https://claude.ai/artifact/2KnWG7TJnbwLyzeTSkLfoy#page-m4 (page "M4 Tracker · Monochrome").

**Goal:** the Tracker tab answers "where did my money go?" for any month: the totals, which categories took the money, how spending moved across the month, and what changed since last month (product brief, questions 1–4). Built on M2's tested report queries in `lib/features/report/` and M3's look (D22).

## Open questions for the owner

Each has a recommended default. "Defaults are fine" is a complete answer.

1. **Page layout.**
   - Default: one scrolling page, in this order: **month switcher** (the same ‹ › and month picker as Transactions) → **totals card** (net, Income, Spent: the M3 card style) → **by category** → **daily trend** → **vs last month**.
   - **Shared month:** the month is the same on both tabs. Picking March on Transactions also shows March on Tracker. (Alternative: each tab keeps its own month.)
2. **Spending by category** (question 2: amount and %).
   - Default: a **donut** in the category colours, with the month's total spending in its centre, and a ranked list below it (icon, name, amount, %, and a thin bar for the share).
   - Small categories: the donut shows the top 5 and merges the rest into **"Other"**. The list always shows every category.
   - Alternative: horizontal bars only, no donut.
3. **Daily trend** (question 3).
   - Default: **a bar per day** for spending, with a dashed line for the daily average. Tap a bar to see that day's total. Days after today are blank in the current month.
   - Alternative: a **cumulative line** (spending so far, day by day), with last month's line in grey behind it, which shows "am I spending faster than last month?"
   - Or both, one after the other.
4. **Vs last month** (question 4).
   - Default: a headline ("Spent 12% more than November") and the categories that **went up** and **went down** most, three each, with the rupiah difference. "Show all" expands the full list.
   - **The month in progress:** M2's query compares with the whole previous month, so on 10 December nearly everything looks "down". Default: compare with **the same days of last month** (1–10 November) while a month is in progress, and with the whole month once it's over. This needs one small change to the query and its tests. (Alternative: always the whole month, labelled "so far".)
5. **Tapping a category** (in the list or the donut).
   - Default: **out of scope** for M4. The report is read-only.
   - Alternative: open Transactions filtered to that category for the month. That needs a filter on the list, which M3 left out.
6. **Out of scope unless the owner wants it:** budgets (M5), income by category, a custom date range or a yearly view, sharing or exporting the report (M6).

## Decided

The owner took every default (2026-12-22):

1. **Layout:** one scrolling page: month switcher → totals card → by category → daily trend → vs last month. **The month is shared** with the Transactions tab (`selectedMonthProvider` is already app-wide).
2. **By category:** a donut in the category colours with the month's spending in its centre: the top 5, then the rest as one grey slice. Below it a ranked list (amount, %, a thin share bar) of the **same top 5, then a grey "N more categories" row that expands** to the rest. Not labelled "Other", since Other is a real category. Percents add up to 100 (largest remainder); a non-zero share under 1% shows "<1%".
3. **Daily trend:** a bar per day, **true to scale** (rent day stands tall: it shows the rent was paid), with a dashed daily-average line. Bars are **off-white in dark mode, black in light**; tap a bar for that day's total and the others dim. Days still to come are dashed outlines.
4. **Vs last month:** a headline ("Spent 12% more than November") plus the top three increases and decreases by category, with "Show all". **While a month is in progress it's compared with the same days of last month** (1–10 Nov on 10 Dec); a finished month is compared with the whole previous month. This changes `watchChangesFromPreviousMonth` and its tests.
5. **Tapping a category:** nothing; the report is read-only in M4.
6. **Out of scope:** budgets (M5), income by category, custom ranges or a yearly view, exporting the report (M6).

## Scope

- **In:**
  - the Tracker screen, replacing the M3 placeholder
  - totals, by category, daily trend and vs last month, as decided above
  - `fl_chart` for the charts
  - Riverpod providers over `ReportRepository`'s existing streams
  - empty month and loading states
  - light and dark, from the existing theme roles (no new hard-coded colours; category colours come from the database)
- **Out:**
  - budgets and category management (M5)
  - export and backup (M6)
  - changes to the Transactions or Portfolio screens, apart from sharing the month

## Tasks

- [x] Ask the open questions; record the answers under "Decided"
- [x] Mockups (HTML artifact, on the existing canvas) of the Tracker tab, light and dark: empty month, typical month, many categories, month in progress. The owner approved them after two changes (top-5 list with "N more", unclipped off-white bars).
- [x] Add `fl_chart`
- [x] Report logic in plain Dart, with unit tests: top 5 plus the rest, whole percents adding to 100 (shared with Portfolio), daily average, the comparison window and its top 3 up/down, the headline change
- [x] Report providers (`.family` per month); the screen tests cover them through the real database
- [x] Tracker screen: month bar (moved out of Transactions into a shared `MonthBar`) and totals card reused from M3
- [x] By category: donut + top 5 + "N more" + widget tests
- [x] Daily trend chart (tap a bar) + widget tests
- [x] Vs last month section + widget tests
- [x] Empty month and loading states + tests
- [x] Phone: smoke test on the Pixel 9 Pro (profile build, the owner's real data)
- [x] Phone: the owner fine-tunes (no changes asked for; fine-tuning can come with a later phase)
- [x] Decisions added to `docs/decisions.md` (D27, D28)
- [x] `CHANGELOG.md`, checklist ticked, roadmap row ✅

## When the phone is needed

Not for the questions or the mockups. It's needed once the Tracker screen runs, to check the charts with real data and for hot-reload fine-tuning.

## Test plan

- Unit tests for every new calculation in `lib/features/report/domain/` (no Flutter needed, like Rust's `#[test]`).
- Repository tests with an in-memory database for any query change.
- Widget tests through a `ProviderContainer` override (the M3 pattern): empty month, typical month, many categories, month in progress, light and dark.
- Charts are checked by their data and labels (what the widget is given), not by pixels.
- `flutter analyze` 0 issues, `flutter test` passes, locally and in CI.
- Smoke test on the Pixel 9 Pro.

## Flutter concepts this phase will introduce

- `fl_chart`: `PieChart` (donut), `BarChart` and/or `LineChart`, their data classes and touch callbacks
- Combining several `StreamProvider`s into one screen state (`AsyncValue` and how to show loading and error)
- `CustomScrollView` with slivers for a long page made of sections
- `AnimatedSize` / `AnimatedSwitcher` for "Show all" and month changes
- Making charts readable to TalkBack (`Semantics` labels on a chart that has no text of its own)
