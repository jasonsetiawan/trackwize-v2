# Roadmap

**Current phase:** M3 (transactions UI), on branch `milestone/m3-transactions-ui`. The open questions are answered (see "Decided" in [milestones/m3-transactions-ui.md](milestones/m3-transactions-ui.md)). Next: the mockups, for the owner to approve before any UI code. M1 (release pipeline) is moved to just before the v2.0.0 release, at the owner's request.

Each milestone, or sub-phase, gets its own `milestone/<slug>` branch off `develop` and its own PR into `develop`. Plan and checklist for each phase: `docs/milestones/<slug>.md`.

Status: ✅ done (merged), 🚧 in progress / in review, ⏳ next, 💤 later.

A phase's PR sets its own row to ✅ in its last commit, so the status is right once the owner merges.

| # | Branch / slug | Scope | Status |
|---|---|---|---|
| M0 | `m0-bootstrap` | Flutter scaffold, lints, CLAUDE.md and docs, Claude Code skills and hook, Dart MCP, CI, Dependabot | ✅ |
| M1 | `m1-release-pipeline` | Release signing (`key.properties`, gitignored), `release.yml` (tag → signed APK on GitHub Releases), `release` skill (develop → main), final package ID (D13) | ⏳ |
| M2 | `m2-data-layer` | Drift schema (accounts, categories, transactions incl. `source`/`rawPayload`, transfers), account balances, seeded categories, repositories, monthly aggregation queries, unit tests. Adds Riverpod and build_runner to CI. | ✅ |
| M3 | `m3-transactions-ui` | Mockup first. Transaction list grouped by day, add/edit/delete form (expense, income, transfer with fee), category and account pickers, `go_router` | 🚧 |
| M4 | `m4-monthly-report` | Mockup first. Month picker, totals, spending-by-category chart, daily trend, month-over-month comparison (`fl_chart`) | ⏳ |
| M5 | `m5-categories-settings` | Account and category management (add, rename, archive, opening balances), optional monthly budgets with progress | ⏳ |
| M6 | `m6-backup-export` | CSV export, JSON backup and restore. Then **v2.0.0 release** (`develop` → `main`). | ⏳ |
| M7 | `m7-receipt-ocr` | On-device receipt OCR (ML Kit) → prefilled form, `source=ocr` | 💤 |
| M8 | `m8-notification-capture` | Bank/e-wallet notification listener, a parser per app, review queue, `/security-review` | 💤 |

## Open decisions

- **M3 design questions** (accounts before M5, app layout, add form, list, visual direction, scope): see [milestones/m3-transactions-ui.md](milestones/m3-transactions-ui.md). Ask the owner before any mockup.

- **Package ID:** see D13 in [decisions.md](decisions.md). Decide in M1.
- **App language:** English for now. Indonesian localisation can come later.
