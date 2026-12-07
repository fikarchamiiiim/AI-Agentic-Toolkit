---
name: code-explainer
description: >-
  Explain code, functions, modules, or full repository architectures in clear, structured human language.
  Use when asked "how does this work?", "explain this code/file/flow", onboarding to an unfamiliar
  codebase, or tracing an end-to-end execution path.
---

# Code Explainer Skill

Translate unfamiliar or complex code into clear, accurate mental models without losing technical fidelity.

## Companion Script

- `python3 ./scripts/repo_map.py [path] [--depth N]` — generates a concise repository map (directory layout, language breakdown, entrypoints, key config files).

## Workflow

1. **Orient First**: Run `python3 ./scripts/repo_map.py` when explaining an unfamiliar repo or module.
2. **Trace Real Execution Paths**: Read the entrypoint, follow callers/callees, and inspect types/schemas before summarizing.
3. **Adapt Depth to the Question**: Keep single-function explanations tight; use a Mermaid diagram for multi-component or async flows.

## Explanation Structure

1. **TL;DR (1–2 sentences)**: What this code exists to do and who calls it.
2. **High-Level Flow**: Numbered step-by-step walkthrough (plus Mermaid `flowchart` or `sequenceDiagram` for multi-hop flows).
3. **Key Components & Data Structures**: Important types, inputs, outputs, and state transitions with exact `file:line` references.
4. **Edge Cases, Side Effects & Gotchas**: Error paths, DB/network I/O, transactions, concurrency, or non-obvious invariants.
5. **Where to Look Next**: Related callers, tests, or config files if the user plans to modify this area.

## Rules & Anti-Patterns

- **Verify every claim against actual source code** — never guess what a helper or external call does without reading it; mark anything inferred explicitly as inferred.
- Keep explanations clear and concise (respond in the language configured in `AGENTS.md`, preserving exact English code identifiers).
- **Don't** dump entire files verbatim or fabricate line numbers/symbol names from memory.
- **Don't** modify any files when explaining code unless explicitly asked.
