# Decision log

Decisions already made, with the reasons. Don't reverse one without asking Jason. When you make a new significant decision, add a row and say so in the PR.

| # | Date | Decision | Why |
|---|---|---|---|
| D1 | 2026-12-19 | Flutter, Android only | Jason's choice. One codebase, and he's learning Flutter. |
| D2 | 2026-12-19 | Offline-first, local SQLite, no backend | Personal financial data stays on the phone. No accounts, no server cost. |
| D3 | 2026-12-19 | IDR only; money stored as `int` rupiah, never `double` | Rupiah has no practical sub-unit, and floating point causes rounding errors in sums. |
| D4 | 2026-12-19 | Manual entry for the MVP. OCR (M7) and notification capture (M8) later. | Get the core loop working first. Notification access is a sensitive permission and fragile, so it needs its own milestone. |
| D5 | 2026-12-19 | Transactions carry `source` (`manual \| ocr \| notification`) and a nullable `rawPayload` from schema v1 | So M7 and M8 need no destructive migration, and the original capture can be re-parsed later. |
| D6 | 2026-12-19 | State management: `flutter_riverpod` with hand-written providers (no codegen) | Testable, standard. Fewer generated files makes it easier to learn. |
| D7 | 2026-12-19 | DB: `drift` | Typed SQL, migrations, and `GROUP BY` aggregates for reports. In-memory DB in tests. |
| D8 | 2026-12-19 | Branching: `main` is release-only (just the README until the first release); `develop` is the default and integration branch; one `milestone/*` branch per phase | Jason wants `main` to stay clean until a real release. |
| D9 | 2026-12-19 | Jason reviews every commit message before the commit; Jason merges every PR; Claude never merges | Jason stays in control of the history and of what lands. |
| D10 | 2026-12-19 | Private repo on a free GitHub plan, so there's no server-side branch protection | Protection comes from the Claude Code deny rules in `.claude/settings.json` and from Jason merging manually. |
| D11 | 2026-12-19 | CI with GitHub Actions; releases as signed APKs on GitHub Releases (M1), no Play Store for now | Free and simple: Jason sideloads onto his own phone. |
| D12 | 2026-12-19 | UI/UX: mockup first, then code. No Figma required. | Jason owns the design decisions. Quick mockups plus hot reload on a real device are enough for a solo app. |
| D13 | 2026-12-19 | Package ID `com.jasonsetiawan.trackwize` is a placeholder | Finalise it before the first public or release build (M1). Changing it later breaks upgrades. |
| D14 | 2026-12-19 | `docs/journal.md` is updated only when Jason asks; `CHANGELOG.md` is updated in every PR | The journal is Jason's curated "where are we" for new sessions. The changelog is the running log, and later the release notes. |
| D15 | 2026-12-19 | Keep CLAUDE.md lean. Details go to `docs/workflow.md`, Flutter conventions to path-scoped `.claude/rules/flutter.md`, and procedures to skills. | CLAUDE.md is in every session's context, while rules and skills load only when relevant. Saves tokens and keeps the hard rules prominent. |
| D16 | 2026-12-20 | Accounts (cash, bank, e-wallet) and transfers are in schema v1. A transfer is never income or spending; its optional fee is saved as a linked expense in the Fees category (found by `systemKey`, not by name), in the same SQL transaction. | Jason's money is spread over several accounts. Adding accounts later would mean moving every existing transaction into a made-up account. A fee really lowers wealth, so it must show in balances and in the report. |
| D17 | 2026-12-20 | Reports use calendar months in local time, as a half-open range [1st 00:00, next 1st 00:00). Dates are stored as Unix seconds; grouping by day happens in Dart. | Jason chose calendar months over a payday cycle. A half-open range has no gaps or overlaps. Dart's `DateTime` handles the phone's time zone, which SQLite's date functions would get wrong. |
| D18 | 2026-12-20 | A transaction's `kind` is copied from its category on save. Accounts and categories are archived, never deleted (foreign keys restrict deletes). | An expense can't be filed under an income category, and history never loses its account or category. |
| D19 | 2026-12-20 | Generated `*.g.dart` files are not committed. CI runs `dart run build_runner build`. | They're build output, like `__pycache__`: committing them would bury every schema change in thousands of generated lines. Cost: run the build once after cloning or pulling a schema change. |
