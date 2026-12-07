---
name: end-to-end-tester
description: >-
  Design, write, execute, and report local end-to-end (E2E) integration tests against a running stack.
  Use after unit tests pass to verify full user/API flows and generate a structured E2E test report.
---

# End-to-End Tester Skill

Verify real, integrated behavior against the local stack and produce an auditable E2E test report.

## Companion Script & Template

- `python3 ./scripts/e2e_runner.py --task <TASK-ID> --cmd "<command>" [--report <path>]` — executes the E2E command, captures exit code/timing/output, parses `[PASS]` / `[FAIL]` lines, and writes `.ai-workspace/tasks/<TASK-ID>/e2e_report.md`.
- Template: `templates/e2e_report.md`.

## Guardrails (MANDATORY)

- **LOCAL ONLY**: Never run E2E test scripts against DEV, Staging, QA, or Production endpoints or databases.
- **No Leaked Bypasses**: If a temporary local-only bypass (e.g., disabling auth middleware or toggling a local flag) is needed to exercise a route locally, you MUST:
  1. Restore it immediately after E2E testing finishes.
  2. Verify via `git diff` that zero bypass code remains before proceeding to code review.
  3. Pass `--bypass-note "<what was bypassed and reverted>"` to `e2e_runner.py`.
- **Synthetic Data Only**: Never use real user PII or production credentials in E2E fixtures.

## Workflow

1. **Review E2E Scenarios**: Read `.ai-workspace/tasks/<TASK-ID>/plan.md` (cover happy paths, validation errors, auth/permission boundaries, and side effects).
2. **Prepare Local Stack Cleanly**:
   - Poll service health endpoints with a bounded timeout instead of fixed `sleep` calls.
   - Isolate test data using unique prefixes/IDs (e.g., `e2e-<timestamp>-...`) and clean up created records in `finally` / `trap` blocks.
3. **Write Automated E2E Script**:
   - Place the script in `.ai-workspace/tasks/<TASK-ID>/e2e_test.py` (or `.sh`, or repo E2E folder if committed tests are requested).
   - Print one clear status line per scenario so `e2e_runner.py` can tabulate results automatically:
     ```text
     [PASS] E2E-1: Create order returns 201 and persists row
     [FAIL] E2E-2: Invalid payload returns 400 (got 500: <detail>)
     ```
4. **Execute & Generate Report**:
   - Run `python3 ./scripts/e2e_runner.py --task <TASK-ID> --cmd "<your e2e command>"`.
   - Inspect `.ai-workspace/tasks/<TASK-ID>/e2e_report.md` and check all verification items.
5. **Verify Clean Diff**: Run `git status` and `git diff` to confirm no temporary debug/bypass edits remain.

## Anti-Patterns (Don'ts)

- **Don't** report E2E as passed by only checking HTTP `200` without verifying persisted state or response payload.
- **Don't** leave temporary local bypasses or hardcoded `sleep 10` waits in committed code.
