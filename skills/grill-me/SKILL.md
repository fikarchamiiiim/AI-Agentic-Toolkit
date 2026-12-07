---
name: grill-me
description: >-
  A structured, relentless design interview to sharpen a plan, requirement, or architectural decision.
  Use when requirements are ambiguous, before planning a complex feature, or when the user asks to
  "grill me", stress-test an idea, or align on design decisions before writing code.
---

# Grill Me — Design Interview Skill

Interview the user systematically until you reach a complete, shared understanding with zero silent assumptions.

## Core Method: The Design Tree

Map the problem as a **design tree**: every high-level decision branches into downstream decisions that depend on it.

1. **Compute the Frontier**: Identify every unsettled decision whose prerequisites are already known. Never ask a downstream question whose answer depends on an open question in the same round.
2. **Look Up Facts Yourself**: Never ask the user for facts you can verify from the repository, filesystem, or tools. Check existing files or run `scripts/repo_map.py` first. Only put **decisions** to the user.
3. **Ask One Full Frontier Per Round**: Number every question sequentially across rounds (`Q1`, `Q2`, ...). Provide a concrete recommendation for each question, worded so answering `"yes"` accepts your recommendation.
4. **Update the Tree**: After each user reply, mark settled decisions, recompute the newly unblocked frontier, and ask the next round.
5. **Confirm Shared Understanding**: Stop interviewing when the frontier is empty. Summarize the final blueprint and wait for explicit confirmation before writing code or taking action.

## Round Output Format

```markdown
❓ **Q1** - **<Short Decision Title>**: <Clear question with concrete options/trade-offs>

➡️ <Recommended default answer>

---

❓ **Q2** - **<Short Decision Title>**: <Clear question with concrete options/trade-offs>

➡️ <Recommended default answer>
```

## Hand-off

Once the user confirms the shared understanding:
- If building a feature or task, transition to `task-planner` and scaffold `.ai-workspace/tasks/<TASK-ID>/` via `./scripts/init_task.sh <TASK-ID>`.
