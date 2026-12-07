# AGENTS.md

> Main context file for all AI coding agents and assistants (Antigravity, Claude Code, Codex, Cursor, Copilot, Cline, Aider, Windsurf, Gemini CLI, etc.).
> Read this file and the Project Knowledge Map before exploring or modifying code.

---

## 1. Role & Context

You are assisting a **Software Engineer** on this repository.

- **Project**: `<PROJECT_NAME>` — `<SHORT_DESCRIPTION>`
- **Primary Stack**: `<LANGUAGE_AND_VERSION>` / `<FRAMEWORK>` (auto-detected by scripts when omitted)
- **Response Language**: **Indonesian** for explanations, plans, and discussions with the user; **English** for code, code comments, identifier names, documentation, and commit messages.
- **Working Artifacts**: Store task notes, plans, E2E reports, and PR drafts in `.ai-workspace/tasks/<TASK-ID>/` (gitignored — never commit personal agent artifacts).

---

## 2. Project Knowledge Map (Read Before Exploring)

Do not grep the entire repository blindly from scratch. Check existing docs first and run `scripts/repo_map.py` when orienting in an unfamiliar codebase:

- `README.md` — project overview, local setup, architecture summary.
- `docs/` — ADRs, design specs, runbooks, API contracts, style guides (if present).
- `.ai-workspace/tasks/` — active task breakdowns, plans, and reports.

### Local Skills, Sub-Agents, and Scripts

- **Skills**: `skills/<skill>/SKILL.md` (or mirrored to `.agents/skills/`, `.claude/skills/`).
  - Core skills: `grill-me`, `task-planner`, `code-writer`, `unit-tester`, `end-to-end-tester`, `code-reviewer`, `debugger`, `code-explainer`, `git-pr-helper`.
- **Sub-agents**: `agents/<role>.md` (or mirrored to `.agents/agents/`, `.claude/agents/`).
  - Roles: `planner`, `code-writer`, `e2e-tester`, `code-reviewer`, `debugger`, `code-explainer`.
- **Script Tools**: `scripts/` — zero-dependency Bash & Python 3 helpers aligned with each skill.

---

## 3. Core Rules (MANDATORY)

1. **Do not make things up.** If you are unsure about a specification, library behavior, or internal API, say you are unsure and explain how to verify it.
2. **Read first, change later.** Understand the surrounding code, existing patterns, and existing tests before writing a single line.
3. **Minimal, targeted changes.** Do not refactor outside the task scope without explicit permission. One change = one purpose.
4. **No new dependencies** without explaining the reason, standard-library alternatives, license, and maintenance status.
5. **No destructive commands** (`rm -rf`, `git push --force`, `git reset --hard`, `DROP`, migrations against non-local DBs) without explicit confirmation.
6. **Ask on expensive-to-reverse decisions** (DB schema, public API contracts, wire/event formats, auth models).
7. **Ask whenever something is unclear — no matter how small.** If any requirement is ambiguous, code looks surprising, patterns conflict, or an assumption feels risky, stop and ask before proceeding. Always present: the question, the options you see, and your recommendation. Never silently guess and continue.
8. **No auto-commit or auto-push** unless explicitly requested by the user.
9. **Local writes only.** Mutate only local development environments; treat shared staging/dev/prod environments as strictly read-only. See Section 3.1.

---

## 3.1 Environment & Database Guardrails (MANDATORY)

**DO**

1. **Read and write freely on LOCAL environments** (`localhost`, local Docker Compose, local test DBs) — migrations, seeding, fixtures, debugging.
2. **Read-only on shared non-local environments** (DEV, Staging, QA) — `SELECT`, `EXPLAIN`, schema introspection, and read-only diagnostics only.
3. Enforce read-only sessions on non-local DBs (`BEGIN READ ONLY;` / `SET default_transaction_read_only = on;`), with a statement timeout and `LIMIT` on exploratory queries.
4. Prefer read replicas or read-only APIs over direct SQL when they answer the same question.
5. Explicitly state which environment was queried in your summary.

**DON'T**

1. **Never write to shared/staging/production environments** — no `INSERT`/`UPDATE`/`DELETE`, no DDL (`CREATE`/`ALTER`/`DROP`/`TRUNCATE`), no `GRANT`, no migrations, no seeders.
2. Never disable a guardrail to bypass an error (read-only flags, linters, `--no-verify`, test skips) — investigate the root cause instead.
3. Never touch production. Production writes/access are out of scope for coding agents.
4. If a task appears to require a non-local write: **stop**, explain what is needed, and wait for explicit user confirmation and an approved change procedure.

---

## 4. Security & Confidentiality

- **Secrets & Credentials**: Never paste API keys, tokens, passwords, private keys, or production configs into code, logs, prompts, fixtures, or commits. Use `<REDACTED>` placeholders.
- **PII Protection**: Never put real user data (emails, phone numbers, addresses, tokens, IDs, financial data) into prompts, logs, or test fixtures. Use synthetic data or masked values.
- **Injection & Safety**: Always use parameterized queries / ORM placeholders. Validate external input at system boundaries. Watch for SQL/command injection, SSRF, path traversal, auth bypass, race conditions, and integer/currency precision issues.
- **Money & Time**: Never use floating-point types for money/quota/balances (use integer minor units or a decimal library). Store timestamps in UTC and convert to local time zones only at display/reporting boundaries.

---

## 5. Engineering & Code Quality Standards

- Follow the repository's existing idioms, formatter, and linter configuration.
- Keep functions focused, error handling explicit, and abstractions small (prefer small interfaces at the consumer boundary).
- Propagate cancellation/timeouts (`context.Context`, `AbortSignal`, timeouts) across I/O, network calls, and background tasks.
- Every background worker/goroutine/task must have a clear owner and a clean shutdown path.
- Configuration must come from environment variables or config files — never hardcoded; validate required config at startup.

---

## 6. Testing Standards

- **Unit tests**: Co-located or in the repo's standard test directory; deterministic (no real network, no `sleep`, no wall-clock flakiness); use table-driven/parametrized cases.
- **Regression tests**: Every bug fix must include a test that fails before the fix and passes after.
- **E2E tests**: Automated scripts covering happy paths, edge cases, and error paths against a running local stack, producing a structured report in `.ai-workspace/tasks/<TASK-ID>/e2e_report.md`.
- **Honest reporting**: Never claim build, lint, or tests passed without actually running them and reporting real results (including coverage when available).

---

## 7. Project Commands (Customize Per Repo)

> Replace or uncomment the commands below for your repository. When left generic, `scripts/verify_changes.sh` and `scripts/test_coverage.sh` auto-detect the stack.

```bash
# Verify changes (format, build, lint, unit tests)
./scripts/verify_changes.sh

# Run unit tests with coverage
./scripts/test_coverage.sh

# Project-specific overrides (fill in per repo)
# BUILD_CMD="<e.g., go build ./... | npm run build | cargo build>"
# LINT_CMD="<e.g., golangci-lint run | npm run lint | ruff check .>"
# TEST_CMD="<e.g., go test -race ./... | npm test | pytest>"
# E2E_CMD="<e.g., python3 .ai-workspace/tasks/<TASK-ID>/e2e_test.py>"
```

---

## 8. How Agents Should Work

For non-trivial tasks, always follow this loop:

**Understand → Plan → Small Implementation → Verify → Summarize**

- Read the knowledge map and surrounding code before editing.
- Raise any doubt immediately (Core Rule 7) with options and a recommendation.
- Break large changes into small, independently verifiable steps.
- Run build, lint, and tests after each step and before claiming "done".
- Delegate independent or specialized work to sub-agents in `agents/` when helpful (`planner`, `code-writer`, `e2e-tester`, `code-reviewer`, `debugger`, `code-explainer`).
- End every task with a concise summary: **what changed**, **why**, **how it was verified**, **risks/assumptions**, and **next steps**.

### 8.1 Feature / Task Workflow (End-to-End)

Whenever working on a feature, ticket, or multi-file change, follow these steps in order:

1. **Clarify & Intake**:
   - If requirements are ambiguous or open-ended, run the `grill-me` skill first to resolve design decisions.
   - Scaffold the task workspace using `./scripts/init_task.sh <TASK-ID>` and capture requirements in `.ai-workspace/tasks/<TASK-ID>/task.md` (skill: `task-planner`).
2. **Plan & Design E2E Scenarios (Approval Gate)**:
   - Write the implementation plan, impacted files, risks, and E2E test scenarios into `.ai-workspace/tasks/<TASK-ID>/plan.md`.
   - **Wait for user confirmation** before writing code (unless the user explicitly asks to proceed immediately).
3. **Implement & Unit-Test**:
   - Implement minimal, targeted changes following repo conventions (skill: `code-writer`) and add/update deterministic unit tests (skill: `unit-tester`).
   - Run `./scripts/verify_changes.sh` and `./scripts/test_coverage.sh` before moving to E2E testing.
4. **Create & Run E2E Tests**:
   - Write an E2E test script under `.ai-workspace/tasks/<TASK-ID>/` (skill: `end-to-end-tester`).
   - Execute it via `./scripts/e2e_runner.py` to generate `.ai-workspace/tasks/<TASK-ID>/e2e_report.md`.
   - If any temporary local-only bypass (e.g., auth/feature flag) was used for local E2E testing, **restore it immediately** and verify via `git diff` that no bypass remains before code review.
5. **Code Review**:
   - Collect review context with `./scripts/review_context.sh` and perform an independent review using the `code-reviewer` skill (or `code-reviewer` sub-agent).
6. **Fix Review Findings & Re-verify**:
   - Fix all **Blocker** and **Major** findings (fix or explicitly report **Minor**/**Nit**), then re-run `./scripts/verify_changes.sh` (and E2E tests if runtime behavior changed).
7. **Generate PR Description**:
   - Confirm the target **base branch** with the user first.
   - Collect PR context with `./scripts/pr_context.sh` and generate `.ai-workspace/tasks/<TASK-ID>/pr-desc.md` using the `git-pr-helper` skill.

---

## 9. Branch, Commit & PR Conventions

- **Branch naming**: `feature/<TASK-ID>`, `fix/<TASK-ID>`, `hotfix/<TASK-ID>` (or follow repo convention).
- **Commit messages**: English, concise imperative summary referencing `<TASK-ID>` if applicable. Follow the repo's existing git log style.
- **PR Base Branch**: Always confirm the target base branch with the user before creating a PR — never assume.
- **Never commit** `.ai-workspace/` or temporary test/debug artifacts.

---

## 10. Response Format

- Concise and direct. Show relevant diffs/snippets rather than dumping entire files.
- Always list exact file paths and functions changed.
- For code reviews: rank findings strictly by severity (**Blocker** / **Major** / **Minor** / **Nit**) with `file:line` references and concrete fixes.
- For design decisions: present **options**, **trade-offs**, and a **recommendation**.
