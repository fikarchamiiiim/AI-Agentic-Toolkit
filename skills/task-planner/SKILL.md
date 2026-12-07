---
name: task-planner
description: >-
  Break down requirements, feature tickets, or complex changes into an actionable task document,
  step-by-step implementation plan, and E2E test scenarios with a user approval gate.
  Use when starting a new feature, elaborating a ticket, or planning multi-file changes.
---

# Task Planner Skill

Turn requirements or tickets into a clear, verifiable plan before any production code is written.

## Companion Scripts & Templates

- `./scripts/init_task.sh <TASK-ID>` — scaffolds `.ai-workspace/tasks/<TASK-ID>/` with `task.md`, `plan.md`, `e2e_report.md`, and `pr-desc.md`.
- `python3 ./scripts/repo_map.py` — orients you in the repository without blind grepping.
- Templates: `templates/task.md`, `templates/plan.md`.

## When to Use vs Skip

- **Use `task-planner`**: New features, multi-file changes, DB/API contract changes, non-trivial bug fixes, or ambiguous requirements.
- **Skip full `.ai-workspace/` scaffolding**: Trivial 1-line fixes (typos, single comment/config tweak) where the user asks to apply directly.

## Workflow

1. **Orient First**:
   - Read `AGENTS.md`, `README.md`, and relevant docs.
   - Run `python3 ./scripts/repo_map.py` when exploring an unfamiliar area.
   - Read the target module, its callers, and existing tests so file paths and symbol names in your plan are 100% verified.
2. **Clarify Ambiguities**:
   - If key requirements, schema/API contracts, or trade-offs are unclear, invoke `grill-me` (or ask focused questions with options + recommendation) before finalizing the plan.
3. **Scaffold Task Workspace**:
   - Run `./scripts/init_task.sh <TASK-ID>`.
   - Fill `.ai-workspace/tasks/<TASK-ID>/task.md` with objective, testable acceptance criteria, explicit out-of-scope items, constraints, and open questions.
4. **Draft Implementation Plan & E2E Scenarios**:
   - Fill `.ai-workspace/tasks/<TASK-ID>/plan.md` with:
     - **Technical Approach**: Design + rationale (and alternatives considered if non-trivial).
     - **Impacted Files Table**: `File Path` | `Action (Create/Modify/Delete)` | `Summary of Change`.
     - **Verifiable Steps**: Small increments ordered by dependency (e.g., schema -> core logic -> handler -> tests), each verifiable via build/test.
     - **Unit & E2E Test Plan**: Cover happy paths, validation errors, auth/permission boundaries, and side effects (`ID`, `Scenario`, `Preconditions`, `Expected Result`).
     - **Risks & Rollback**: Concrete failure modes, mitigation, and safe revert steps.
5. **Approval Gate (MANDATORY)**:
   - Present a concise summary of `plan.md` and ask the user for confirmation before proceeding to `code-writer` (unless the user explicitly instructed to implement immediately).

## Anti-Patterns (Don'ts)

- **Don't** invent file paths or function names without verifying they exist in the repository.
- **Don't** write vague steps like *"Update backend and add tests"* — specify exact files, functions, and test cases.
- **Don't** start implementing code while `Open Questions` remain unresolved.
