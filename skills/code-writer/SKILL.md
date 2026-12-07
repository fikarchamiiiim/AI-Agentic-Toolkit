---
name: code-writer
description: >-
  Write clean, minimal, idiomatic production code following repository conventions and an approved plan.
  Use when implementing new features, applying bug fixes, or making targeted code changes.
---

# Code Writer Skill

Implement approved changes in small, targeted, verifiable increments without breaking existing conventions or scope.

## Companion Script

- `./scripts/verify_changes.sh` — auto-detects the stack (Go, Node/TS, Python, Rust, Makefile) and runs format checks, build/compile, linter, and unit tests.

## Rules & Workflow

1. **Read Before Writing**:
   - Inspect surrounding files, error handling conventions, logging style, and existing tests.
   - Follow the approved `.ai-workspace/tasks/<TASK-ID>/plan.md` if one exists.
2. **Minimal, Targeted Changes**:
   - One change = one purpose. Do not opportunistically refactor unrelated code.
   - Never add new third-party dependencies without explaining why stdlib/existing deps are insufficient, plus license and maintenance status.
3. **Engineering Hygiene**:
   - Keep functions focused and cohesive; handle all errors explicitly.
   - Propagate cancellation/timeouts across I/O boundaries.
   - Never hardcode secrets, tokens, or environment-specific URLs.
   - Never use floating-point types for money/quota/balances; store timestamps in UTC.
   - Use parameterized queries / safe APIs to prevent injection vulnerabilities.
4. **Pair With Tests**:
   - Write or update deterministic unit tests alongside production code (see `unit-tester` skill).
   - For bug fixes, always add a regression test reproducing the bug.
5. **Verify Every Increment**:
   - Run `./scripts/verify_changes.sh` after each meaningful step and before declaring completion.
   - Report actual command output — never claim checks passed if they were not run.
6. **Stop on Doubt**:
   - If you encounter unexpected state, conflicting patterns, or an ambiguous edge case, stop and ask the user with options and a recommendation.
