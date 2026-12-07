# AI Agentic Toolkit

A portable, stack-agnostic AI engineering toolkit containing a complete development workflow (`AGENTS.md`), 9 specialized **Skills**, 6 **Sub-agent** role definitions, 4 task **Templates**, and 9 zero-dependency **Script Tools** (Bash + Python 3 stdlib).

Designed to work across multi-agent environments: **Antigravity**, **Claude Code** (`.claude/`), **Codex / DSH / Cursor** (`.agents/`), and any agent that reads `AGENTS.md`.

---

## Package Layout

```text
ai-agentic-toolkit/
├── AGENTS.md                        # Core rules, guardrails, and end-to-end dev workflow
├── README.md                        # This guide
├── .gitignore
├── templates/                       # Markdown templates used by init_task.sh & debugger
│   ├── task.md
│   ├── plan.md
│   ├── e2e_report.md
│   ├── pr-desc.md
│   └── rca.md
├── skills/                          # 9 portable skills (SKILL.md)
│   ├── grill-me/SKILL.md
│   ├── task-planner/SKILL.md
│   ├── code-writer/SKILL.md
│   ├── unit-tester/SKILL.md
│   ├── end-to-end-tester/SKILL.md
│   ├── code-reviewer/SKILL.md
│   ├── debugger/SKILL.md
│   ├── code-explainer/SKILL.md
│   └── git-pr-helper/SKILL.md
├── agents/                          # 6 sub-agent role definitions (read-only vs read-write)
│   ├── planner.md
│   ├── code-writer.md
│   ├── e2e-tester.md
│   ├── code-reviewer.md
│   ├── debugger.md
│   └── code-explainer.md
└── scripts/                         # 9 zero-dependency helper scripts
    ├── install.sh
    ├── init_task.sh
    ├── verify_changes.sh
    ├── test_coverage.sh
    ├── e2e_runner.py
    ├── review_context.sh
    ├── collect_diag.sh
    ├── repo_map.py
    └── pr_context.sh
└── tests/                           # Zero-dependency unit tests (Python stdlib unittest)
    └── test_toolkit.py
```

---

## Quick Start

### 1. Install Into a Target Repository

```bash
# Copy toolkit files into your project (recommended for self-contained repos)
./scripts/install.sh --target /path/to/your-repo

# Or use symlinks so updates to this toolkit reflect automatically
./scripts/install.sh --target /path/to/your-repo --mode symlink

# Preview without writing anything
./scripts/install.sh --target /path/to/your-repo --dry-run

# Check for drift between toolkit and target repo
./scripts/install.sh --target /path/to/your-repo --check
```

### 2. Install Skills Globally (Antigravity & Claude Code)

```bash
./scripts/install.sh --global --mode symlink
```

### 3. Customize `AGENTS.md` Per Repo

Open `AGENTS.md` in your target repository and fill in:
- Section 1 (`<PROJECT_NAME>`, `<PRIMARY_STACK>`)
- Section 7 (optional `BUILD_CMD`, `LINT_CMD`, `TEST_CMD` overrides if auto-detection needs custom commands)
- Add `.ai-workspace/` to the target repo's `.gitignore`.

---

## Development Lifecycle & Component Map

| Lifecycle Phase | Skill | Sub-Agent (`Access`) | Script Tool |
| --- | --- | --- | --- |
| 0. Clarify ambiguous design | `grill-me` | `planner` (`read-only`) | `scripts/repo_map.py` |
| 1. Intake & planning (approval gate) | `task-planner` | `planner` (`read-only`) | `scripts/init_task.sh` |
| 2. Implementation | `code-writer` | `code-writer` (`read-write`) | `scripts/verify_changes.sh` |
| 3. Unit testing & coverage | `unit-tester` | `code-writer` (`read-write`) | `scripts/test_coverage.sh` |
| 4. Local E2E testing & report | `end-to-end-tester` | `e2e-tester` (`read-write`) | `scripts/e2e_runner.py` |
| 5. Independent code review | `code-reviewer` | `code-reviewer` (`read-only`) | `scripts/review_context.sh` |
| 6. Bug / incident investigation | `debugger` | `debugger` (`read-only`) | `scripts/collect_diag.sh` |
| 7. Codebase onboarding / explanation | `code-explainer` | `code-explainer` (`read-only`) | `scripts/repo_map.py` |
| 8. Commit & PR preparation | `git-pr-helper` | *(coordinator)* | `scripts/pr_context.sh` |

---

## Script Reference

```bash
# Scaffold .ai-workspace/tasks/FEAT-101/{task.md,plan.md,e2e_report.md,pr-desc.md}
./scripts/init_task.sh FEAT-101

# Generate a compact overview of any repo/directory
python3 ./scripts/repo_map.py /path/to/repo --depth 3

# Auto-detect stack (Go/Node/Python/Rust/Make) and run build + lint + unit tests
./scripts/verify_changes.sh

# Auto-detect stack and run unit tests with coverage
./scripts/test_coverage.sh

# Run local E2E command and generate .ai-workspace/tasks/FEAT-101/e2e_report.md
python3 ./scripts/e2e_runner.py --task FEAT-101 --cmd "python3 .ai-workspace/tasks/FEAT-101/e2e_test.py"

# Collect diff, stats, and hygiene scan for code review
./scripts/review_context.sh main

# Collect sanitized git + toolchain + redacted log diagnostics for debugging
./scripts/collect_diag.sh /path/to/app.log

# Collect commits, grouped files, and pre-PR safety checks
./scripts/pr_context.sh main
```
