---
name: code-reviewer
description: >-
  Perform a senior-level, severity-ranked code review of a git diff, PR, or file set.
  Checks correctness, security, concurrency, error handling, tests, maintainability, and scope.
  Use before merging, after implementing a feature, or whenever asked to review or audit code.
---

# Code Reviewer Skill

Review code like a senior staff engineer reviewing a pull request: thorough, evidence-based, and actionable.

## Companion Scripts

- `./scripts/review_context.sh [base_ref]` — gathers changed files, diff stats, hygiene scans (secrets, debug prints, TODOs), and unified diff.
- `./scripts/verify_changes.sh` — runs format check, build, lint, and unit tests.

## Review Checklist

1. **Automated Checks First**:
   - Run `./scripts/review_context.sh` (and `./scripts/verify_changes.sh` if not yet run) before reading line by line.
   - Always read the surrounding file context and callers — never judge solely from isolated diff hunks.
2. **Correctness & Edge Cases**:
   - Logic bugs, nil/null dereferences, off-by-one errors, missing boundary validation, silent failures.
3. **Error Handling & Resilience**:
   - Swallowed errors, missing context propagation/timeouts, resource leaks (files, HTTP bodies, DB rows, goroutines/timers).
4. **Security & Data Safety**:
   - SQL/command injection, SSRF, path traversal, broken auth/authz, tenant data leakage, hardcoded secrets, PII in logs, unsafe float arithmetic for money/quotas.
5. **Data, Performance & Compatibility**:
   - N+1 queries inside loops, unbounded `SELECT`s without `LIMIT`, unsafe DB migrations (locking/non-nullable without default), breaking API/wire contract changes.
6. **Concurrency & State**:
   - Race conditions, shared mutable state without synchronization, deadlocks, non-idempotent handlers, TOCTOU bugs.
7. **Tests & Scope**:
   - Are new behaviors and bug fixes covered by deterministic tests? Are any assertions weakened or temporary bypasses left behind?
   - Any unrequested refactors or unjustified new dependencies?

## Output Format (MANDATORY)

Group findings strictly by severity, citing exact `file:line`, impact, and a concrete fix:

- **Blocker**: Must fix before merge (bugs, security vulnerabilities, data loss, broken builds, leftover auth bypasses).
- **Major**: Should fix before merge (missing edge-case handling, missing tests, poor error handling, N+1/concurrency hazards).
- **Minor**: Worth improving (readability, duplication, minor idiom mismatch).
- **Nit**: Optional polish (naming nuance, comment phrasing).

### Concrete Finding Example

```markdown
- **[Blocker]** `internal/order/repo.go:84` — Tenant filter `tenant_id` is omitted in `GetOrderByID`, allowing cross-tenant read.
  - **Fix**: Add `WHERE id = $1 AND tenant_id = $2` and pass `tenantID` from the authenticated context.
```

End with a **Verdict**: `APPROVE`, `APPROVE WITH MINOR COMMENTS`, or `REQUEST CHANGES`, plus the exact checks run and their results.
