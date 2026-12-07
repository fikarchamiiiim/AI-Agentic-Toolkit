---
name: code-reviewer
description: >-
  Perform a senior-level, severity-ranked code review of a git diff, PR, or file set.
  Checks correctness, security, concurrency, error handling, tests, maintainability, and scope.
  Use before merging, after implementing a feature, or whenever asked to review or audit code.
---

# Code Reviewer Skill

Review code like a senior staff engineer reviewing a pull request: thorough, evidence-based, and actionable.

## Companion Script

- `./scripts/review_context.sh [base_ref]` — gathers changed files, diff stats, full unified diff, and runs available static checks/linters.

## Review Checklist

1. **Automated Checks First**:
   - Run `./scripts/review_context.sh` (or `./scripts/verify_changes.sh`) to inspect build, lint, static analysis, and diff stats before reading line by line.
2. **Correctness & Edge Cases**:
   - Logic bugs, nil/null dereferences, off-by-one errors, missing boundary validation, silent failures.
3. **Error Handling & Resilience**:
   - Swallowed errors, missing context propagation/timeouts, resource leaks (files, connections, goroutines/timers).
4. **Security & Data Safety**:
   - SQL/command injection, SSRF, path traversal, broken auth/authz, tenant data leakage, hardcoded secrets, PII in logs, unsafe float arithmetic for money/quotas.
5. **Concurrency & State**:
   - Race conditions, shared mutable state without synchronization, deadlocks, non-idempotent handlers, TOCTOU bugs.
6. **Tests & Verification**:
   - Are new behaviors and bug fixes covered by deterministic tests? Are any assertions weakened or temporary bypasses left behind?
7. **Scope & Maintainability**:
   - Unrequested refactors, unnecessary new dependencies, unclear naming, over-engineering.

## Output Format (MANDATORY)

Group findings strictly by severity, with exact `file:line` references and concrete fixes:

- **Blocker**: Must fix before merge (bugs, security vulnerabilities, data loss, broken builds, leftover auth bypasses).
- **Major**: Should fix before merge (missing edge-case handling, missing tests, poor error handling, performance/concurrency hazards).
- **Minor**: Worth improving (readability, duplication, minor idiom mismatch).
- **Nit**: Optional polish (naming nuance, comment phrasing).

End with a **Verdict**: `APPROVE`, `APPROVE WITH MINOR COMMENTS`, or `REQUEST CHANGES`, plus a summary of automated checks run.
