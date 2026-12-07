---
name: git-pr-helper
description: >-
  Draft clean commit messages and structured Pull Request descriptions from git diff and commit history,
  with pre-PR safety checks and base-branch confirmation. Use when preparing a commit, PR description,
  or release/change summary for reviewers.
---

# Git & PR Helper Skill

Generate accurate, reviewer-friendly commit messages and PR descriptions grounded in the actual `git diff`.

## Companion Script & Template

- `./scripts/pr_context.sh [base_branch]` — collects current branch, diff stats, commits ahead of base, changed files grouped by directory, and runs pre-PR safety checks (uncommitted files, `.ai-workspace/` leaks, secrets, debug prints, TODOs).
- Template: `templates/pr-desc.md`.

## Mandatory Safety Rules

- **Never auto-commit or auto-push** unless explicitly requested by the user.
- **Always confirm the target PR base branch** with the user (e.g., `main`, `development`, `release/*`) before finalizing or opening a PR.
- Flag every warning reported by `pr_context.sh` before generating the final PR description.

## Workflow

1. **Confirm Base Branch**: Ask the user which base branch the PR targets if not already specified.
2. **Collect Diff Context**: Run `./scripts/pr_context.sh <base_branch>` (and inspect `git diff <base_branch>...HEAD` for behavioral details).
3. **Inspect Verification Status**: Check whether unit tests, lint, E2E report (`.ai-workspace/tasks/<TASK-ID>/e2e_report.md`), and code review are complete. Only mark `[x]` for checks you directly observed passing.
4. **Generate Output**:
   - **Commit message**: English, imperative mood, matching the repo's `git log` style (e.g., `feat(auth): validate webhook HMAC signature`).
   - **PR description**: Save to `.ai-workspace/tasks/<TASK-ID>/pr-desc.md` (following `templates/pr-desc.md`), grouped by layer (Core/Logic, API/Contracts, Data/Config, Tests), with Verification checklist and Risks/Rollback notes.

## Anti-Patterns (Don'ts)

- **Don't** list files or changes you didn't verify in `git diff` — only describe actual diff contents.
- **Don't** check `[x]` on Verification items that were skipped or not re-run after the final edit.
- **Don't** assume `main` is the base branch when the repo uses `development` or `release/*` — always confirm.
