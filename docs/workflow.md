# Workflow and environment

## Branching model (D8)

- **`main`:** release-only. Until the first release it holds only `README.md`. It is updated only by a release PR from `develop`.
- **`develop`:** the integration branch and GitHub default branch. Every work PR targets it.
- **`milestone/<slug>`:** one per phase, off `develop`, for example `milestone/m4-monthly-report`. Large milestones may be split (`m4a-…`, `m4b-…`).
- **`release/vX.Y.Z`:** the version bump for a release, off `develop`, with a PR into `develop` (see Release).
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

## Release (M1)

The `release` skill runs these steps. One release is two PRs and a tag:

1. **Version PR:** a `release/vX.Y.Z` branch off `develop` sets `version: X.Y.Z+N` in `pubspec.yaml` and turns `## [Unreleased]` into `## [X.Y.Z] - date` in `CHANGELOG.md`. A PR into `develop`, merged by the owner (Rebase and merge). The build number (`+N`) must increase every time, or Android refuses the update.
2. **Release PR:** `develop` → `main`, merged by the owner with **Create a merge commit**.
3. **Tag:** Claude tags `main`'s merge commit `vX.Y.Z` and pushes only the tag.
4. **`release.yml`** runs on the tag:
   - checks the tag against `pubspec.yaml` and cuts the notes from `CHANGELOG.md` (`tool/release_check.dart`)
   - builds the release APK, signed from the repository secrets
   - refuses an APK that isn't signed by the owner's key (it checks the certificate's SHA-256)
   - publishes a GitHub Release with `trackwize-vX.Y.Z.apk` and its `.sha256`

   On a PR that touches `release.yml`, `android/` or the script, the same workflow runs as a **dry run**: it builds and checks the signed APK and uploads it as a workflow artifact (kept 7 days), with no Release. Dependabot PRs skip it, because they can't read the secrets.
5. **Install:** on the phone, download the APK from the Release and open it.

### Signing

- **The upload key** is a PKCS12 keystore, made with `keytool` (alias `upload`), kept **outside the repo**, and backed up with its password by the owner. If it's lost, Android won't install any later APK over the app, so every update would be a fresh install restored from a backup.
- **Its certificate's SHA-256** is `b3ecb905cb2dfc80ef1f6e39697bf1419e3042fce47429656b4dc51bc67e07a1`. This is public. Check an APK with `apksigner verify --print-certs <apk>`. The certificate also holds the name and place the owner typed into `keytool`, so anyone with the APK can read them.
- **Locally**, `android/key.properties` (gitignored) holds `storeFile`, `storePassword`, `keyAlias` and `keyPassword`. Use forward slashes in `storeFile`, because a backslash is an escape in `.properties` files. Without the file, a release build is signed with the debug key.
- **In CI**, four repository secrets: `ANDROID_KEYSTORE_BASE64` (the `.jks` file, base64), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD`. The owner sets them with `gh secret set`. Claude may not.
- **Moving from a debug build.** An APK signed with a different key can't install over the app. Back up (Settings › Backup & export) → uninstall → install the release → restore. This was done once, in M1. The owner chose to start fresh, without restoring. Every later release installs as an update.
- **A stale build:** if a release build fails with `package dev.flutter.plugins.integration_test does not exist`, run `flutter clean`. It's a plugin list left over from a debug build.

## Journal and changelog

- **`docs/journal.md`:** where the project stands, newest entry first. Updated **only when Jason asks**, via `/update-journal`. Every session reads the top entry first.
- **`CHANGELOG.md`:** follows the [Keep a Changelog](https://keepachangelog.com) format. Every PR adds its user-visible and tooling changes under `## [Unreleased]`. At release time that section becomes `## [X.Y.Z] - date`.

## Permissions (`.claude/settings.json`)

- **Pre-approved:**
  - `flutter`, `dart`
  - read-only `git` commands, `git add`, branch switching
  - pushing `milestone/*` and `release/*` branches
  - `git tag -a v*` and pushing a `v*` tag alone (a tag followed by anything else, such as a branch, is denied)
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
