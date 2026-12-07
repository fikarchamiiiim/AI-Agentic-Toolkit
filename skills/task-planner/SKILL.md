---
name: task-planner
description: >-
  Break down requirements, feature tickets, or complex changes into an actionable task document,
  step-by-step implementation plan, and E2E test scenarios with a user approval gate.
  Use when starting a new feature, elaborating a ticket, or planning multi-file changes.
---

# Task Planner Skill

Turn requirements or tickets into a clear, verifiable plan before any production code is written.

## Companion Script

- `./scripts/init_task.sh <TASK-ID>` — scaffolds `.ai-workspace/tasks/<TASK-ID>/` with `task.md`, `plan.md`, `e2e_report.md`, and `pr-desc.md`.
- `python3 ./scripts/repo_map.py` — orients you in the repository without blind grepping.

## Workflow

1. **Orient First**:
   - Read `AGENTS.md`, `README.md`, and relevant docs.
   - Run `python3 ./scripts/repo_map.py` if exploring an unfamiliar area.
   - Read the surrounding code and existing tests for the target module.
2. **Clarify Ambiguities**:
   - If key requirements or trade-offs are unclear, invoke `grill-me` (or ask focused questions with options + recommendation) before finalizing the plan.
3. **Scaffold Task Workspace**:
   - Run `./scripts/init_task.sh <TASK-ID>`.
   - Fill `.ai-workspace/tasks/<TASK-ID>/task.md` with objective, acceptance criteria, out-of-scope items, constraints, and open questions.
4. **Draft Implementation Plan & E2E Scenarios**:
   - Fill `.ai-workspace/tasks/<TASK-ID>/plan.md` with:
     - Technical approach & rationale (plus alternatives if non-trivial).
     - Exact file table (`File Path`, `Action`, `Summary of Change`).
     - Small, independently verifiable implementation steps.
     - Unit test plan (happy paths, edge cases, regressions).
     - E2E test scenario table (`ID`, `Scenario`, `Preconditions`, `Expected Result`).
     - Risks, rollback strategy, and explicit assumptions.
5. **Approval Gate (MANDATORY)**:
   - Present a concise summary of `plan.md` and ask the user for confirmation before proceeding to `code-writer` (unless the user explicitly instructed to implement immediately).
