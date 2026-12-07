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
   - Inspect surrounding files, error handling conventions, logging style, and existing tests before editing.
   - Follow `.ai-workspace/tasks/<TASK-ID>/plan.md` if one exists.
2. **Minimal, Targeted Changes**:
   - One change = one purpose. Do not opportunistically refactor unrelated code or reformat untouched files.
   - Reuse existing repo helpers, base classes, and patterns before introducing new abstractions or duplicating logic.
   - Never add new third-party dependencies without explaining why stdlib/existing deps are insufficient, plus license and maintenance status.
3. **Engineering Hygiene**:
   - **Explicit errors & safe logging**: Never swallow errors silently (`_ = err`, bare `except: pass`, empty `catch {}`); wrap/add context at boundaries, and never log PII, tokens, or credentials.
   - **Resource cleanup & concurrency**: Always close files, HTTP bodies, and DB rows/cursors (`defer`, `with`, `try/finally`); ensure background workers/goroutines have a clear owner and clean shutdown path.
   - **Timeouts & cancellation**: Propagate `context.Context`, `AbortSignal`, or explicit timeouts across all DB, HTTP, and queue I/O.
   - **Transactions, idempotency & compatibility**: Keep DB transaction boundaries narrow; ensure retryable handlers/consumers are idempotent; preserve backward compatibility on API/DB/event contracts and validate required config at startup.
   - **Security & precision**: Use parameterized queries, validate inputs at boundaries, never hardcode secrets/URLs, never use floats for money/quotas/balances, and store timestamps in UTC.
   - **Clean helpers**: Keep functions small with shallow nesting and early returns.
4. **Pair With Tests**:
   - Write or update deterministic unit tests alongside production code (see `unit-tester` skill).
   - For bug fixes, always add a regression test reproducing the bug first.
5. **Verify Every Increment**:
   - Run `./scripts/verify_changes.sh` after each meaningful step and before declaring completion.
   - Report exact commands run and real output — never claim checks passed if they were not run or were skipped.
6. **Stop on Doubt**:
   - If you hit unexpected state, conflicting patterns, or an ambiguous edge case, stop and ask the user with options and a recommendation.

## Anti-Patterns (Don'ts)

- **Don't** disable linters (`// nolint`, `# noqa`, `@ts-ignore`) or weaken tests to force a green build — fix the root cause.
- **Don't** leave debug prints (`fmt.Println`, `console.log`, `pdb.set_trace`) or `TODO` hacks behind.
- **Don't** auto-commit or auto-push unless explicitly requested by the user.
