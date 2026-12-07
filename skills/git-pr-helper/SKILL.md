---
name: git-pr-helper
description: >-
  Draft clean commit messages and structured Pull Request descriptions from git diff and commit history,
  with pre-PR safety checks and base-branch confirmation. Use when preparing a commit, PR description,
  or release/change summary for reviewers.
---

# Git & PR Helper Skill

Generate accurate, reviewer-friendly commit messages and PR descriptions grounded in the actual `git diff`.

## Companion Script

- `./scripts/pr_context.sh [base_branch]` — collects current branch, diff stats, commits ahead of base, changed files grouped by directory, and scans the diff for leftover debug statements, TODOs, or secret patterns.

## Mandatory Safety Rules

- **Never auto-commit or auto-push** unless explicitly requested by the user.
- **Always confirm the target PR base branch** with the user (e.g., `main`, `development`, `release/*`) before finalizing or opening a PR.
- Flag any suspicious patterns found by `pr_context.sh` (hardcoded secrets, leftover auth bypasses, debug prints, `.ai-workspace/` files staged).

## Workflow

1. **Confirm Base Branch**: Ask the user which base branch the PR targets if not already specified.
2. **Collect Diff Context**: Run `./scripts/pr_context.sh <base_branch>`.
3. **Inspect Verification Status**: Check whether unit tests, lint, E2E report (`.ai-workspace/tasks/<TASK-ID>/e2e_report.md`), and code review are complete. Report only checks that were actually run.
4. **Generate Output**:
   - **Commit message**: English, imperative mood, matching the repo's `git log` convention.
   - **PR description**: Save to `.ai-workspace/tasks/<TASK-ID>/pr-desc.md` (following `templates/pr-desc.md`), grouped by layer (Core/Logic, API/Contracts, Data/Config, Tests), with Verification checklist and Risks/Rollback notes.
