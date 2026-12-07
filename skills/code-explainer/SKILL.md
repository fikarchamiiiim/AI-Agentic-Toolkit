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

## Explanation Structure

Adapt depth to what the user asked (a single function vs a whole service):

1. **TL;DR (1–2 sentences)**: What this code exists to do and who calls it.
2. **High-Level Flow**: Step-by-step walkthrough (or Mermaid flowchart/sequence diagram for multi-component flows).
3. **Key Components & Data Structures**: Explain important types, inputs, outputs, and state transitions with exact `file:line` references.
4. **Edge Cases, Side Effects & Gotchas**: Error paths, DB/network I/O, concurrency, implicit assumptions, or non-obvious constraints.
5. **Where to Look Next**: Related callers, tests, or config files if the user plans to modify this area.

## Rules

- **Verify every claim against actual source code** — never guess what a helper or external call does without reading it.
- Keep language clear and direct (respond in Indonesian for explanations per `AGENTS.md`, while preserving exact English code identifiers).
- Do not modify any files when explaining code unless explicitly asked.
