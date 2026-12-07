---
name: end-to-end-tester
description: >-
  Design, write, execute, and report local end-to-end (E2E) integration tests against a running stack.
  Use after unit tests pass to verify full user/API flows and generate a structured E2E test report.
---

# End-to-End Tester Skill

Verify real, integrated behavior against the local stack and produce an auditable E2E test report.

## Companion Script

- `python3 ./scripts/e2e_runner.py --task <TASK-ID> --cmd "<command>" [--report <path>]` — runs the E2E test command, records exit code, timing, and output, and writes `.ai-workspace/tasks/<TASK-ID>/e2e_report.md`.

## Guardrails (MANDATORY)

- **LOCAL ONLY**: Never run E2E test scripts against DEV, Staging, QA, or Production environments.
- **No Leaked Bypasses**: If a temporary local-only bypass (such as disabling an auth middleware or toggling a local flag) is needed to exercise a route locally, you MUST:
  1. Restore it immediately after E2E testing finishes.
  2. Verify via `git diff` that zero bypass code remains before proceeding to code review.
  3. Explicitly document in `e2e_report.md` that a temporary bypass was used and reverted.
- **Synthetic Data Only**: Never use real user PII or production credentials in E2E fixtures.

## Workflow

1. **Review E2E Scenarios**: Read the E2E scenarios defined in `.ai-workspace/tasks/<TASK-ID>/plan.md` (cover happy paths, validation errors, auth/permission boundaries, and side effects).
2. **Prepare Local Stack**: Ensure required local services/databases are running and seeded cleanly.
3. **Write Automated E2E Script**:
   - Place the script in `.ai-workspace/tasks/<TASK-ID>/e2e_test.py` (or `.sh`/repo E2E folder if committed tests are requested).
   - Print clear per-scenario `PASS` / `FAIL` lines with diagnostic details on failure.
   - Clean up or isolate created test data where practical.
4. **Execute & Generate Report**:
   - Run via `python3 ./scripts/e2e_runner.py --task <TASK-ID> --cmd "<your e2e command>"`.
   - Inspect `.ai-workspace/tasks/<TASK-ID>/e2e_report.md` and enrich the scenario summary table with concrete findings.
5. **Verify Clean Diff**: Run `git status` and `git diff` to confirm no temporary debug/bypass edits remain.
