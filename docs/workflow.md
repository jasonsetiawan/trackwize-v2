# Workflow and environment

## Branching model (D8)

- **`main`:** release-only. Until the first release it holds only `README.md`. It is updated only by a release PR from `develop`.
- **`develop`:** the integration branch and GitHub default branch. Every work PR targets it.
- **`milestone/<slug>`:** one per phase, off `develop`, for example `milestone/m4-monthly-report`. Large milestones may be split (`m4a-…`, `m4b-…`).
- **`dependabot/*`:** dependency-update PRs into `develop`. Jason reviews and merges them like any other PR.

## Phase loop: one phase is one branch and one PR

1. `start-phase`: sync `develop`, create the branch, and write the checklist in `docs/milestones/<slug>.md`. The first commit sets the roadmap row to 🚧 and updates the **Current phase** line.
2. Code with tests.
3. `propose-commit`: Jason approves each message before the commit (D9).
4. The last commit ticks the checklist, sets the roadmap row to ✅ and updates `CHANGELOG.md`.
5. `open-pr`: push, `gh pr create --base develop`, then watch CI until it's green.
6. Jason merges.
   - Recommended: **Rebase and merge**, which keeps the reviewed commits.
   - Avoid squash: it throws away the reviewed messages.
7. `after-merge`: sync `develop`, then delete the merged branch locally and remotely, and prune.

## Release (pipeline built in M1)

1. A release PR from `develop` → `main`. Jason merges it with **Create a merge commit**.
2. Tag `vX.Y.Z` on `main` and push the tag.
3. The tag triggers `release.yml`, which builds the signed APK and attaches it to a GitHub Release, with the CHANGELOG section as the notes.
4. Bump `version:` in `pubspec.yaml` in the release PR. The build number (`+N`) must increase every time.

M1 adds a `release` skill that automates this.

## Journal and changelog

- **`docs/journal.md`:** where the project stands, newest entry first. Updated **only when Jason asks**, via `/update-journal`. Every session reads the top entry first.
- **`CHANGELOG.md`:** follows the [Keep a Changelog](https://keepachangelog.com) format. Every PR adds its user-visible and tooling changes under `## [Unreleased]`. At release time that section becomes `## [X.Y.Z] - date`.

## Permissions (`.claude/settings.json`)

- **Pre-approved:**
  - `flutter`, `dart`
  - read-only `git` commands, `git add`, branch switching
  - pushing `milestone/*` branches
  - `gh pr create/view/list/checks/diff` and `gh run`
- **Always asks Jason:** `git commit`, so he sees the message; force-deleting a branch.
- **Denied:**
  - force-push, `reset --hard`
  - pushing to `main` or `develop`
  - `gh pr merge`, `gh repo delete`, `gh secret`
  - `rm -rf`
  - reading `*.jks`, `key.properties` or `.env`
- **Why it matters:** the repo is private on a free plan, so GitHub enforces no branch protection (D10). These rules and Jason's manual merges are the only guard.

## UI/UX process (D12)

For any phase that adds or changes a screen:

1. **Before coding,** make a mockup of each screen: an HTML page or artifact, or a Figma frame Jason provides. Cover the main states: empty, typical, long list, error.
2. Jason gives feedback. Revise until he approves.
3. Implement only the approved design.
4. Jason fine-tunes on the device with hot reload.

## Environment

- **Repo:** `jasonsetiawan/trackwize-v2`.
  - Private, on a free plan.
  - Default branch: `develop`.
  - Merged branches are auto-deleted.
- **Dev machine:** Windows 11. Shells are PowerShell and Git Bash.
  - Flutter 3.41.6 (stable) / Dart 3.11.4, pinned in CI. JDK 17 (Temurin).
  - Android SDK at `C:\Android`. `platform-tools` is on PATH.
- **Test device:** Pixel 9 Pro, Android 17 (API 37), id `47061FDAP0011M`, over USB or wireless adb.
- **Claude Code:**
  - Dart MCP server in `.mcp.json`.
  - A PostToolUse hook (`.claude/hooks/format_dart.dart`) formats each edited `.dart` file.
