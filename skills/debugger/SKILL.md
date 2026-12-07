---
name: debugger
description: >-
  Investigate bugs, failing tests, runtime errors, stack traces, hangs, and performance anomalies
  using structured Root Cause Analysis (RCA). Use when asked "why did this fail?", pasting logs
  or stack traces, or debugging unexpected behavior.
---

# Debugger Skill

Find the true root cause with evidence instead of guessing or patching symptoms.

## Companion Script

- `./scripts/collect_diag.sh [log_file]` — captures git state, recent commits, runtime versions, and filtered error/traceback lines with automatic secret redaction.

## Investigation Workflow

1. **Gather Evidence**:
   - Read the exact error message, stack trace, or failing test output.
   - Run `./scripts/collect_diag.sh` when diagnosing environment, regression, or log-based issues.
   - Respect Environment Guardrails: **read-only** on any non-local environment; never mutate staging/dev/prod.
2. **Reproduce Reliably**:
   - Identify the minimal reproduction steps or failing unit test. If you cannot reproduce locally, state clearly what is missing.
3. **Form & Test Hypotheses**:
   - Trace execution from the failure site backward to the origin of bad state/input.
   - Narrow down with targeted reads, logs, or `git log`/`git bisect` — do not make blind trial-and-error edits.
4. **Produce Root Cause Analysis (RCA)** (use `templates/rca.md` when documenting to `.ai-workspace/tasks/<TASK-ID>/rca.md`):
   - **Symptom**: What failed and where (`file:line`).
   - **Root Cause**: The exact mechanism causing the failure (distinguish trigger vs underlying cause).
   - **Impact / Blast Radius**: What else might be affected by the same pattern.
   - **Fix Plan**: Minimal, safe fix + regression test that fails before the fix and passes after.
5. **Verify Fix**:
   - Confirm the new regression test passes and run `./scripts/verify_changes.sh`.
