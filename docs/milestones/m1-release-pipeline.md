# M1: Release pipeline

> **Status: done** (2026-12-31), apart from the PR's dry run, ticked once it passes. Started 2026-12-30. The phone now runs a release build signed with the owner's key, so v2.0.0 (`+2`) installs over it as an update.

**Goal:** a version tag on `main` turns into a signed APK on GitHub Releases, with the CHANGELOG section as the notes, and a `release` skill walks `develop` → `main` → tag. The final package ID is chosen (D13) before the first release build, because changing it later means a fresh install. After M1 comes the **v2.0.0 release**.

## Questions asked

1. **Package ID (D13).** Recommended: keep `com.jasonsetiawan.trackwize`. It's unique, reads well, and nothing outside the phone depends on it, because there's no Play Store (D11). Other options: `io.github.jasonsetiawan.trackwize` (a domain the owner controls through GitHub), or another name.
2. **Who pushes the release tag.** Recommended: the `release` skill pushes `vX.Y.Z` after the owner merges the release PR, through a new permission that only allows `git push origin v*` tags. The other option is that the owner pushes the tag by hand, and the skill prints the command.
3. **Version for the first release.** Recommended: `2.0.0+2`. The build number must go above the `+1` the owner's debug installs already use.

## Decided

1. **The package ID stays `com.jasonsetiawan.trackwize`** (D13 finalised). Only the template's TODO comments go. Docs, commits and skills say "the owner", never the owner's name.
2. **The `release` skill pushes the tag**, through a permission that allows only `git push origin v*`.
3. **The first release is `2.0.0+2`.**

## Things the owner does (Claude can't, by rule)

Claude never reads `*.jks` or `key.properties` and never runs `gh secret`, so these steps are the owner's. The plan gives the exact commands.

- **Make the upload keystore** with `keytool`, which asks for the passwords itself, and keep it **outside the repo**. Back it up somewhere safe, such as a password manager or an offline drive. If it's lost, every later APK is signed with a new key, and Android refuses it as an update: a fresh install, restored from a backup (M6), every time.
- **Write `android/key.properties`** (gitignored) pointing at the keystore, for local release builds.
- **Add four repository secrets** for CI: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.
- **Move the data across once.** The phone's current app is signed with the debug key, so the release APK can't install over it, even with the same package ID. Back up (M6) → uninstall → install the release → restore.

## Decided without asking (constraints)

- **Signing in Gradle reads `android/key.properties` when it exists.** Without it, a release build falls back to the debug key, so `flutter run --release` still works on a machine with no keystore. `release.yml` refuses to build if the secrets are missing, so a debug-signed APK can never reach a Release.
- **The tag must match `pubspec.yaml`.** `release.yml` fails if `vX.Y.Z` isn't the `version:` in the tagged commit.
- **One universal APK** (`flutter build apk --release`). No per-ABI split: there's one phone, and a single file is simplest to sideload.
- **Release notes** are the `## [X.Y.Z]` section of `CHANGELOG.md`, cut out by a small script. A missing section fails the release.
- **A dry run on PRs.** `release.yml` also runs on pull requests that touch it or `android/`. It builds the signed APK and uploads it as a workflow artifact, but creates no Release. This tests signing before anything reaches `main`.
- **The APK's file name** is `trackwize-vX.Y.Z.apk`. A `SHA-256` checksum goes beside it.
- **The Release is a full release, not a draft.** The owner merged the release PR, and that is the review.

## Scope

- **In:**
  - Release signing config in `android/app/build.gradle.kts`, with `key.properties` gitignored (it already is)
  - the final package ID (D13): confirmed as is
  - `.github/workflows/release.yml`: on a `v*` tag, build, sign, check the version, and publish the GitHub Release with notes; a dry run on PRs
  - the `release` skill: a release PR from `develop` to `main` (version bump, CHANGELOG `[Unreleased]` → `[X.Y.Z] - date`), then the tag after the owner merges
  - docs: `workflow.md` release section, `decisions.md`, CHANGELOG
- **Out:**
  - the v2.0.0 release itself, which follows M1
  - Play Store, app bundles (`.aab`), in-app update checks
  - a new app icon or name
  - the open Dependabot PRs (#10–#14). The owner merges them, ideally before the release.

## Tasks

- [x] Ask the open questions; record the answers under "Decided"
- [x] Package ID: kept (D13, D43); the template's TODO comments replaced by notes
- [x] Signing: a `signingConfigs.release` read from `key.properties`, with the debug fallback, and teaching comments
- [x] The owner: keystore, `key.properties`, the four secrets (exact commands given)
- [x] Local check: `flutter build apk --release`; `apksigner verify --print-certs` shows the owner's certificate (SHA-256 `b3ecb905…`), not the debug one
- [x] `release.yml`: the tag trigger, the version check, the keystore decoded from the secret, the build, the certificate check, the checksum, the notes, `gh release create`; the PR dry run
- [ ] Dry run green on this PR (it checks the APK carries the owner's certificate)
- [x] `release` skill (`.claude/skills/release/SKILL.md`), its permissions in `.claude/settings.json`, and `after-merge` cleaning up `release/*`
- [x] Docs: `workflow.md` (the release steps, signing, the secrets, the data move), `CLAUDE.md` (skills line, `release/*` branches)
- [x] Phone: back up → uninstall the debug build → install the locally built release APK (same key as CI), `2.0.0` (versionCode 1). The owner chose a fresh start over restoring the backup (it stays in Downloads or Drive). Claude didn't check the launch: the phone disconnected after the install.
- [x] Decisions added to `docs/decisions.md` (D43–D45; D13 marked final)
- [x] `CHANGELOG.md`, checklist ticked, roadmap row ✅

## When the phone is needed

For the final checks only: installing the release-signed APK and moving the owner's real data across with a backup and a restore. **Back up first.** Uninstalling deletes the app's data.

## Test plan

- `flutter analyze` 0 issues, `flutter test` passes, and `flutter build apk --debug` works after the package ID change, locally and in CI.
- `flutter build apk --release` locally with `key.properties`; `apksigner verify --print-certs` shows the owner's certificate. Without `key.properties` the build still works, on the debug key.
- The PR dry run of `release.yml` passes, and its artifact is signed with the owner's certificate.
- The version check fails for a tag that doesn't match `pubspec.yaml`, and the notes script fails for a missing section. Both are tested locally on the script.
- On the phone: the release APK installs, launches, and the restored data matches the backup.
- The tag path itself (the Release being created) is first exercised by the v2.0.0 release.

## Flutter concepts this phase will introduce

- Build modes: debug (JIT, hot reload) vs release (AOT-compiled Dart, minified Java and Kotlin), and why a release build is faster and smaller
- Android app signing: the keystore, the alias, and why Android refuses an update signed with a different key
- `applicationId` (the app's identity on the phone) vs `namespace` (the Kotlin and Java package for generated code)
- The Gradle Kotlin DSL: `signingConfigs`, `buildTypes`, and reading a properties file in a build script
- `version: X.Y.Z+N` in `pubspec.yaml` becoming `versionName` and `versionCode`
- GitHub Actions: a tag trigger, secrets, `permissions: contents: write`, and build artifacts
