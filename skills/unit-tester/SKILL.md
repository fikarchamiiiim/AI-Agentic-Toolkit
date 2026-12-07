---
name: unit-tester
description: >-
  Write, expand, and fix deterministic unit tests, mocks/fakes, regression tests, and coverage checks.
  Use when asked to write tests, increase coverage, add a regression test for a bug, or fix flaky tests.
---

# Unit Tester Skill

Design and maintain fast, deterministic, high-signal unit tests that verify behavior rather than implementation trivia.

## Companion Script

- `./scripts/test_coverage.sh [path_or_filter]` — auto-detects stack (Go, Node/TS, Python, Rust) and runs unit tests with coverage reporting.

## Principles

1. **Deterministic & Isolated**:
   - Zero real network calls, zero `sleep`s, zero reliance on wall-clock time (`time.Now()` / `Date.now()`) or test execution order.
   - Inject clocks, ID/UUID generators, and external clients (DB, HTTP, queues) via small consumer-side interfaces or fakes.
   - Use temp directories (`t.TempDir()`, `tmp_path`, `tempfile.TemporaryDirectory`) for filesystem tests so runs leave no debris.
2. **Table-Driven / Parametrized Cases**:
   - Group related scenarios cleanly: happy path, boundary values (`0`, empty, max), invalid inputs, error propagation, and concurrency/race edge cases.
   - Go: `for _, tc := range tests { t.Run(tc.name, func(t *testing.T) { ... }) }`
   - Python: `@pytest.mark.parametrize(...)` or `with self.subTest(case=case):`
   - JS/TS: `it.each([...])(...)`
3. **Bug Fix = Regression Test**:
   - Write a test that reproduces the exact bug and **fails** before the fix for the right reason, then verify it **passes** after the fix.
4. **Meaningful Assertions**:
   - Assert observable outputs, state transitions, and error types/messages — not private helper call counts unless the interaction itself is the contract.

## Workflow

1. Inspect existing test files in the target package/module to match framework, helpers, fixtures, and naming conventions.
2. Write focused unit tests covering all branches of the changed code.
3. Run `./scripts/test_coverage.sh` (and race detector where supported, e.g. `go test -race -count=1 ./...`).
4. Report exact pass/fail counts and real coverage percentages observed from command output.

## Anti-Patterns (Don'ts)

- **Don't** delete or weaken an existing assertion just to make a failing test pass.
- **Don't** mock the unit under test itself or write tautological tests that only assert mock return values.
- **Don't** use real PII, production credentials, or shared staging DBs in test fixtures.
