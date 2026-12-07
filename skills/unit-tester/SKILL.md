---
name: unit-tester
description: >-
  Write, expand, and fix deterministic unit tests, mocks/fakes, regression tests, and coverage checks.
  Use when asked to write tests, increase coverage, add a regression test for a bug, or fix flaky tests.
---

# Unit Tester Skill

Design and maintain fast, deterministic, high-signal unit tests that verify behavior rather than implementation trivia.

## Companion Script

- `./scripts/test_coverage.sh [path_or_filter]` — auto-detects stack (Go, Node/TS, Python, Rust, Makefile) and runs unit tests with coverage reporting.

## Principles

1. **Deterministic & Isolated**:
   - No real network calls, no real sleeps, no reliance on wall-clock time or test execution order.
   - Mock/fake external boundaries (DB, HTTP clients, clocks, queues) using small consumer-side interfaces.
2. **Table-Driven / Parametrized Cases**:
   - Group related scenarios cleanly: happy path, boundary values, invalid inputs, error propagation, concurrency/race edge cases.
3. **Bug Fix = Regression Test**:
   - Reproduce the bug in a failing test first, verify it fails for the right reason, then confirm it passes after the fix.
4. **Meaningful Assertions**:
   - Assert observable outputs, state transitions, and error contracts — not private helper call counts unless interaction itself is the contract.
   - Never weaken or delete an existing assertion just to make a test pass.

## Workflow

1. Inspect existing test files in the target package/module to match test framework, helpers, fixtures, and naming conventions.
2. Write focused unit tests covering all branches of the changed code.
3. Run `./scripts/test_coverage.sh` (and race detector where supported, e.g. `go test -race`).
4. Report exact pass/fail counts and real coverage percentages.
