# Trackwize V2

An offline-first Android app (Flutter) that turns day-to-day transactions into a monthly financial report ("where did my money go?"). It's a personal app; V2 is a from-scratch rewrite.

**Jason** is the solo developer and only user. He's new to Flutter and fluent in Python, Rust and C++. He owns product and UI decisions, **approves every commit message** and **merges every PR**. Claude does the implementation, tests, git, PRs and CI.

## Start of every session

1. Run `git status`, `git branch --show-current`, `git log --oneline -n 5` and `gh pr list --state open`.
2. Read the **top entry** of [docs/journal.md](docs/journal.md) (where we are) and the **Current phase** in [docs/roadmap.md](docs/roadmap.md).
3. Summarise the state in 2–3 lines. If the task doesn't fit the current phase, say so before starting.

## Docs (read when relevant)

| Doc | Read it when |
|---|---|
| [docs/product.md](docs/product.md) | Deciding scope or features. Check the **non-goals**. |
| [docs/decisions.md](docs/decisions.md) | Before changing anything architectural. Don't reverse a decision without asking. |
| [docs/workflow.md](docs/workflow.md) | Git, branching, releases, permissions, UI/UX process, environment details |
| `docs/milestones/<slug>.md` | Working on that phase (its plan and checklist) |
| [CHANGELOG.md](CHANGELOG.md) | Updated in every PR, under `## [Unreleased]` |
| `.claude/rules/flutter.md` | Loads automatically when touching `lib/` or `test/` (teaching rule, architecture) |

## Hard rules

- **Branches:**
  - `main` is release-only.
  - `develop` is the default and integration branch.
  - Work happens on `milestone/<slug>` off `develop`, with a PR into `develop`. A release's version bump goes on `release/vX.Y.Z`, the same way (the `release` skill).
  - Never commit or push to `main` or `develop`.
- **Commits:**
  - Use the `propose-commit` skill: show the message, then **wait for Jason's approval**.
  - Conventional Commits.
  - Never amend or squash approved commits.
- **Never:**
  - `gh pr merge`
  - force-push or `reset --hard`
  - read or print secrets (`*.jks`, `key.properties`, `.env`)
  - `gh secret`
- If a rule or a permission deny blocks something that seems necessary, explain why and ask Jason. Don't work around it.
- **Update `docs/journal.md` only when Jason asks** (`/update-journal`).

## Workflow skills

`start-phase` → code → `propose-commit` (repeat) → `open-pr` → Jason merges → `after-merge`. To ship a version: `release` (version PR, release PR into `main`, then the tag that publishes the signed APK). User-only: `/update-journal`. Each skill holds its full steps.

## Commands

| Task | Command |
|---|---|
| Install deps | `flutter pub get` |
| Codegen (from M2) | `dart run build_runner build` |
| Format | `dart format .` (a hook formats each edited `.dart` file) |
| Analyze, must be 0 issues | `flutter analyze` |
| Test | `flutter test` |
| Run on phone | `flutter run -d <id>` (`flutter devices`; a one-shot smoke test adds `--no-resident`) |
| On-device tests (phone only, not in CI) | `flutter test integration_test -d <id>` |

## Environment

- **Machine:** Windows 11 (PowerShell and Git Bash), Flutter 3.41.6, Android SDK at `C:\Android`.
- **Test device:** Pixel 9 Pro. Not always connected.
- **Repo:** `jasonsetiawan/trackwize-v2` (private).

## Definition of done (every PR)

- Format is clean, analyze shows 0 issues, and tests pass, locally and in CI.
- Unit tests cover new logic. Widget tests cover new screens.
- Smoke-tested on the device, or the PR says it wasn't.
- Milestone checklist ticked. Roadmap row set to ✅ in the last commit.
- `CHANGELOG.md` updated.
- New decisions added to `docs/decisions.md`.
- The PR lists the **Flutter concepts introduced**.
