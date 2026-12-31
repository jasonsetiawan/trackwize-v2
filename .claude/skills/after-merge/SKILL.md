---
name: after-merge
description: After Jason merges a PR on GitHub. Syncs develop locally, deletes merged milestone/* and release/* branches locally and on GitHub, and prunes stale remote refs. Use when Jason says "merged", "I merged the PR", or asks to clean up branches.
---

# Clean up after a merge

1. **Confirm the merge.** Find the PR for the branch:
   ```sh
   gh pr list --state merged --head <branch> --json number,mergedAt,headRefName
   ```
   If the PR is not merged, stop and say so. Never delete an unmerged branch.
2. **Sync develop:**
   ```sh
   git switch develop
   git pull --ff-only origin develop
   ```
3. **Delete the remote branch,** if GitHub didn't auto-delete it:
   ```sh
   git ls-remote --exit-code --heads origin <branch> && git push origin --delete <branch>
   ```
4. **Delete the local branch.** Use `git branch -d <branch>`. If git refuses because the PR was squash- or rebase-merged (the SHAs differ), use `git branch -D <branch>`, but only after step 1 confirmed the PR was merged.
5. **Prune stale refs:** `git fetch --prune`. Then list any other local `milestone/*` or `release/*` branches whose PR is merged, and offer to delete them too.
6. **Report** what was deleted. After a release PR into `main`, nothing is deleted (`develop` stays); the `release` skill goes on to tag `main`. The roadmap needs no edit, because the merged PR already set its phase to ✅. Suggest the next ⏳ phase from `docs/roadmap.md`. Never commit directly on `develop`.
