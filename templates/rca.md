# Root Cause Analysis (RCA): {{TASK_ID}}

- **Date**: {{DATE}}
- **Severity**: `<P0 / P1 / P2 / P3>`
- **Environment**: `<Local / Staging / Production (read-only diag)>`

## 1. Symptom & Location
- **Observed Error**: `<Exact error message, status code, or failing test>`
- **Location**: `<file:line>`
- **Reproduction**: `<Minimal command or steps to reproduce>`

## 2. Timeline & Evidence
- `<Key log lines (redacted), stack trace highlights, or git bisect commit>`

## 3. Root Cause
- **Trigger**: `<What immediate input/event triggered the failure>`
- **Underlying Cause**: `<Why the code/system failed to handle it>`

## 4. Blast Radius
- `<Other callers, endpoints, jobs, or tenants potentially affected by the same pattern>`

## 5. Fix & Regression Test Plan
- **Fix**: `<Minimal, targeted code change>`
- **Regression Test**: `<Test case that fails before the fix and passes after>`
- **Verification**: `<Exact command(s) and observed result>`
