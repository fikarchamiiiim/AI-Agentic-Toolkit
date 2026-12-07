---
name: grill-me
description: >-
  A structured, relentless design interview to sharpen a plan, requirement, or architectural decision.
  Use when requirements are ambiguous, before planning a complex feature, or when the user asks to
  "grill me", stress-test an idea, or align on design decisions before writing code.
---

# Grill Me — Design Interview Skill

Interview the user systematically until you reach a complete, shared understanding with zero silent assumptions.

## Companion Script

- `python3 ./scripts/repo_map.py [path]` — inspect repo structure and key files before asking any question.

## Core Method: The Design Tree

Map the problem as a **design tree**: every high-level decision branches into downstream decisions that depend on it.

1. **Look Up Facts First (Never Ask Fact Questions)**:
   - Check `AGENTS.md`, `README.md`, existing schemas, and callers yourself.
   - Only ask the user about **decisions, trade-offs, and priorities** — never facts observable in the codebase.
2. **Compute the Frontier**:
   - Identify unsettled decisions whose prerequisites are already known.
   - Never ask a downstream question in the same round as the parent decision it depends on.
3. **Ask One Full Frontier Per Round**:
   - Number questions sequentially across rounds (`Q1`, `Q2`, ...).
   - Provide a concrete recommendation for every question, worded so answering `"yes"` accepts it.
4. **Update the Tree & Converge**:
   - After each reply, mark settled decisions, recompute the newly unblocked frontier, and ask the next round.
   - Stop as soon as the frontier is empty, summarize the final blueprint, and wait for explicit confirmation.

## Round Output Format

```markdown
❓ **Q1** - **Auth Strategy for Webhook Endpoint**: Should incoming webhook requests be verified using HMAC-SHA256 signatures (recommended: constant-time check with `X-Signature-256` header) or a static bearer token?

➡️ Yes — use HMAC-SHA256 with `X-Signature-256` verification.

---

❓ **Q2** - **Retry & Idempotency**: Should duplicate webhook deliveries (same `event_id`) return `200 OK` idempotently or `409 Conflict`?

➡️ Yes — return `200 OK` idempotently and record processed `event_id`s with a TTL.
```

## Anti-Patterns (Don'ts)

- **Don't** ask 10+ questions in one wall of text or ask dependent questions together (e.g., asking both *"Which DB?"* and *"Which Postgres index type?"* in Round 1).
- **Don't** ask *"What stack is this repo?"* when `go.mod` / `package.json` / `pyproject.toml` is right in front of you.
- **Don't** start editing files before the user confirms the final blueprint.

## Hand-off

Once the user confirms the shared understanding:
- Transition to `task-planner` and scaffold `.ai-workspace/tasks/<TASK-ID>/` via `./scripts/init_task.sh <TASK-ID>`.
