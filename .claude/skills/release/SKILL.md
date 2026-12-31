---
name: release
description: Release a new Trackwize version. Bumps the version and the CHANGELOG on a release/vX.Y.Z branch (PR into develop), opens the release PR from develop into main, and after the owner merges it, tags main with vX.Y.Z so release.yml publishes the signed APK on GitHub Releases. Use when the owner says "release", "ship v2.0.0", "cut a release" or similar.
---

# Release a version

One release is **two PRs and a tag**. The owner merges both PRs; Claude never merges and never pushes to `main` or `develop`.

1. **Pre-flight.** Stop and tell the owner if any of these fail:
   - `git status --porcelain` is empty, and `develop` is synced: `git switch develop`, `git pull --ff-only origin develop`, `git fetch --prune --tags`.
   - No open `milestone/*` PRs that belong in this release (`gh pr list --state open`). List open Dependabot PRs and ask whether to merge them first.
   - The latest CI run on `develop` is green (`gh run list --branch develop --workflow CI --limit 1`).
   - The repository secrets exist. Claude can't check them (`gh secret` is denied), so ask the owner. The four names: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.
2. **Agree on the version.** Read `version:` in `pubspec.yaml` and the last tag (`git tag --list 'v*' --sort=-v:refname | head -n 1`). Propose `X.Y.Z+N`, following Semantic Versioning, with `N` one more than the current build number. The build number must always increase, or Android refuses the update. Wait for the owner's answer.
3. **The version PR into `develop`:**
   - `git switch -c release/vX.Y.Z` off `develop`.
   - Set `version: X.Y.Z+N` in `pubspec.yaml`.
   - In `CHANGELOG.md`, rename `## [Unreleased]` to `## [X.Y.Z] - YYYY-MM-DD` (today) and add an empty `## [Unreleased]` above it. Tidy the section if needed (it becomes the Release notes); ask before rewording entries.
   - Check: `dart run tool/release_check.dart vX.Y.Z <scratch>/notes.md` passes, and show the owner the notes it wrote.
   - Run `flutter analyze` and `flutter test`. Commit through `propose-commit` (`chore(release): vX.Y.Z`).
   - `git push -u origin release/vX.Y.Z`, then `gh pr create --base develop --title "chore(release): vX.Y.Z"`. Watch CI with `gh pr checks <n> --watch`.
   - Ask the owner to merge it (**Rebase and merge**), then sync `develop` again.
4. **The release PR from `develop` into `main`:**
   - `gh pr create --base main --head develop --title "release: vX.Y.Z"`. The body is the CHANGELOG section, plus a reminder of the one-time steps below if this is the first release.
   - Watch CI. Ask the owner to merge it with **Create a merge commit** (never squash or rebase into `main`).
5. **Tag `main`:**
   - `git fetch origin main`. Check that `origin/main`'s tip is the merge commit of the release PR (`git log -1 origin/main`), and that its `pubspec.yaml` says `X.Y.Z+N`.
   - `git tag -a vX.Y.Z origin/main -m "Trackwize vX.Y.Z"`, then `git push origin vX.Y.Z`. Push only the tag, never a branch.
6. **Watch the release:** `gh run list --workflow Release --limit 1`, then `gh run watch <id>`. If it fails, read `gh run view <id> --log-failed` and tell the owner. Don't delete or move a pushed tag without asking. A fix usually means a new patch version.
7. **Hand off.** Give the owner the Release URL (`gh release view vX.Y.Z --json url`), the APK's name and SHA-256, and how to install it: download the APK on the phone and open it. Then run `after-merge` to delete `release/vX.Y.Z`.

## If the update won't install

Android refuses an APK signed with a different key ("App not installed", or `INSTALL_FAILED_UPDATE_INCOMPATIBLE` from adb). Since M1, the phone runs a build signed with the owner's key, so this should only happen if a debug build was installed in between. Never uninstall to fix it without asking. Remind the owner, **in this order**: back up (Settings › Backup & export) to a folder outside the app, uninstall, install the release APK, then restore. Uninstalling deletes the app's data, so the backup must come first.
