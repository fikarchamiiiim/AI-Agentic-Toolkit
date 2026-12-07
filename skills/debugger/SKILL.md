---
name: debugger
description: >-
  Investigate bugs, failing tests, runtime errors, stack traces, hangs, and performance anomalies
  using structured Root Cause Analysis (RCA). Use when asked "why did this fail?", pasting logs
  or stack traces, or debugging unexpected behavior.
---

# Debugger Skill

Find the true root cause with evidence instead of guessing or patching symptoms.

## Companion Script & Template

- `./scripts/collect_diag.sh [log_file]` — captures git state, recent commits, runtime versions, and filtered error/traceback lines with automatic secret redaction.
- Template: `templates/rca.md` (save RCA notes to `.ai-workspace/tasks/<TASK-ID>/rca.md` when investigating a tracked incident/bug).

## Investigation Workflow

1. **Gather Evidence (Read-Only)**:
   - Read the exact error message, stack trace, or failing test output.
   - Run `./scripts/collect_diag.sh [log_file]` when diagnosing environment, regression, or log-based issues.
   - Respect Environment Guardrails: **strictly read-only** on any non-local environment; never mutate staging/dev/prod.
2. **Reproduce Reliably**:
   - Isolate the minimal reproduction command or failing unit test. If you cannot reproduce locally, state clearly what input/state is missing.
3. **Choose Strategy by Failure Mode**:
   - **Regression** (*"used to work"*): Use `git log -n 10` or `git bisect` to pinpoint the exact introducing commit.
   - **Wrong value / crash**: Trace backward from the failure site to where the bad state/input originated.
   - **Hang / deadlock**: Inspect lock acquisition order, unbuffered channels, missing timeouts, or unclosed resources.
   - **Flaky test**: Check shared global state, wall-clock time, map iteration order, or unawaited async goroutines/promises.
4. **Produce Root Cause Analysis (RCA)** (following `templates/rca.md`):
   - **Symptom & Location** (`file:line` + exact error).
   - **Root Cause**: Distinguish the immediate trigger from the underlying mechanism.
   - **Blast Radius**: Other callers, endpoints, or jobs sharing the same pattern.
   - **Fix & Regression Test**: Minimal fix + test that fails before the fix and passes after.
5. **Verify Fix**:
   - Confirm the new regression test fails without the fix, passes with it, and run `./scripts/verify_changes.sh`.

## Anti-Patterns (Don'ts)

- **Don't** apply blind trial-and-error edits hoping the error disappears.
- **Don't** mask symptoms (e.g., adding `try/catch` or `if x == nil { return nil }` without understanding why `x` was nil).
- **Don't** paste unredacted tokens, passwords, or PII into RCA docs or responses.
