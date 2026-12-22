# Roadmap

**Current phase:** M5a (accounts, the credit type and the negative balance fix) is in progress on `milestone/m5a-accounts`; M5b (categories and budgets) follows. M1 (release pipeline) is moved to just before the v2.0.0 release, at the owner's request.

Each milestone, or sub-phase, gets its own `milestone/<slug>` branch off `develop` and its own PR into `develop`. Plan and checklist for each phase: `docs/milestones/<slug>.md`.

Status: ✅ done (merged), 🚧 in progress / in review, ⏳ next, 💤 later.

A phase's PR sets its own row to ✅ in its last commit, so the status is right once the owner merges.

| # | Branch / slug | Scope | Status |
|---|---|---|---|
| M0 | `m0-bootstrap` | Flutter scaffold, lints, CLAUDE.md and docs, Claude Code skills and hook, Dart MCP, CI, Dependabot | ✅ |
| M1 | `m1-release-pipeline` | Release signing (`key.properties`, gitignored), `release.yml` (tag → signed APK on GitHub Releases), `release` skill (develop → main), final package ID (D13) | ⏳ |
| M2 | `m2-data-layer` | Drift schema (accounts, categories, transactions incl. `source`/`rawPayload`, transfers), account balances, seeded categories, repositories, monthly aggregation queries, unit tests. Adds Riverpod and build_runner to CI. | ✅ |
| M3 | `m3-transactions-ui` | Mockup first. Transaction list grouped by day, add/edit/delete form (expense, income, transfer with fee), category and account pickers, `go_router`; Portfolio balances; select to delete; month picker | ✅ |
| M4 | `m4-monthly-report` | Mockup first. Totals (reusing M3's month picker), spending-by-category chart, daily trend, month-over-month comparison (`fl_chart`) | ✅ |
| M5a | `m5a-accounts` | Mockup first. Account management (add, edit, archive, opening balances, icon and colour). A **credit** account type (credit card). Fix found in M3: only a credit account may go below Rp 0. Saving an entry (add, edit, transfer amount + fee) that would leave a non-credit account negative is blocked with a message. Deleting one that would (e.g. the salary that paid for later expenses) is still allowed, but the delete sheet warns first: "Cash would go to −Rp 25.000". | 🚧 |
| M5b | `m5b-categories-budgets` | Mockup first. Category management (add, rename, archive, icon and colour), optional monthly budgets per category with progress (schema v3, hand-written migration, D20). | ⏳ |
| M6 | `m6-backup-export` | CSV export, JSON backup and restore. Then **v2.0.0 release** (`develop` → `main`). | ⏳ |
| M7 | `m7-receipt-ocr` | On-device receipt OCR (ML Kit) → prefilled form, `source=ocr` | 💤 |
| M8 | `m8-notification-capture` | Bank/e-wallet notification listener, a parser per app, review queue, `/security-review` | 💤 |

## Open decisions

- **Package ID:** see D13 in [decisions.md](decisions.md). Decide in M1.
- **App language:** English for now. Indonesian localisation can come later.
