#!/usr/bin/env python3
"""
e2e_runner.py — Execute an E2E test command locally and generate a structured Markdown report.
Zero external dependencies (Python 3 stdlib only).
"""

import argparse
import datetime
import os
import re
import subprocess
import sys
import time
from pathlib import Path


ANSI_RE = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")
SCENARIO_RE = re.compile(r"^\s*(?:\[(PASS|FAIL)\]|(PASS|FAIL)\s*[:|-])\s*(.+)$", re.IGNORECASE)


def check_git_diff_stat(cwd: Path) -> str:
    try:
        res = subprocess.run(
            ["git", "diff", "--stat"],
            cwd=str(cwd),
            capture_output=True,
            text=True,
            timeout=10,
        )
        if res.returncode == 0:
            return res.stdout.strip() or "(clean working tree)"
    except Exception:
        pass
    return "(git status unavailable)"


def parse_scenarios(output: str) -> list[tuple[str, str]]:
    scenarios = []
    for raw_line in output.splitlines():
        line = ANSI_RE.sub("", raw_line)
        m = SCENARIO_RE.match(line)
        if m:
            status = (m.group(1) or m.group(2)).upper()
            desc = m.group(3).strip()
            scenarios.append((status, desc))
    return scenarios


def build_report(
    task_id: str,
    cmd: str,
    exit_code: int,
    duration: float,
    output: str,
    env_label: str,
    bypass_note: str,
    git_stat: str,
) -> str:
    now = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    overall = "PASS" if exit_code == 0 else f"FAIL (exit code {exit_code})"
    scenarios = parse_scenarios(output)

    if scenarios:
        rows = "\n".join(
            f"| E2E-{idx} | {desc} | **{status}** |"
            for idx, (status, desc) in enumerate(scenarios, start=1)
        )
    else:
        rows = f"| E2E-1 | Full E2E command execution | **{'PASS' if exit_code == 0 else 'FAIL'}** |"

    max_chars = 12000
    trimmed_output = output if len(output) <= max_chars else (
        output[:max_chars] + f"\n... [truncated {len(output) - max_chars} chars]"
    )

    return f"""# E2E Test Report: {task_id}

- **Executed At**: {now}
- **Environment**: {env_label}
- **Command**: `{cmd}`
- **Overall Result**: **{overall}**
- **Duration**: {duration:.2f}s
- **Temporary Bypasses Used**: {bypass_note}

## 1. Scenario Results

| ID | Scenario | Result |
| --- | --- | --- |
{rows}

## 2. Execution Output

```text
{trimmed_output.strip() or "(no output)"}
```

## 3. Working Tree Snapshot (`git diff --stat`)

```text
{git_stat}
```

## 4. Verification Checklist

- [{'x' if exit_code == 0 else ' '}] E2E suite exited cleanly (code 0)
- [ ] Confirmed zero temporary local bypasses remain in `git diff`
- [ ] Local test data cleaned up or isolated
"""


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Run a local E2E test command and generate a Markdown report."
    )
    parser.add_argument("--task", required=True, help="Task or ticket ID (e.g., FEAT-101)")
    parser.add_argument("--cmd", required=True, help="Shell command to execute E2E tests")
    parser.add_argument(
        "--report",
        help="Output report path (default: .ai-workspace/tasks/<TASK>/e2e_report.md)",
    )
    parser.add_argument(
        "--cwd",
        default=".",
        help="Working directory for running the command (default: current directory)",
    )
    parser.add_argument(
        "--env-label",
        default="Local",
        help="Environment label for the report (default: Local)",
    )
    parser.add_argument(
        "--bypass-note",
        default="None",
        help="Document any temporary local bypass used and reverted (default: None)",
    )
    parser.add_argument(
        "--timeout",
        type=int,
        default=600,
        help="Command timeout in seconds (default: 600)",
    )
    args = parser.parse_args()

    cwd = Path(args.cwd).resolve()
    report_path = (
        Path(args.report)
        if args.report
        else cwd / ".ai-workspace" / "tasks" / args.task / "e2e_report.md"
    )
    report_path.parent.mkdir(parents=True, exist_ok=True)

    print(f"==> Running E2E for {args.task}: {args.cmd}")
    start = time.monotonic()
    try:
        proc = subprocess.run(
            args.cmd,
            shell=True,
            cwd=str(cwd),
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            timeout=args.timeout,
        )
        exit_code = proc.returncode
        output = proc.stdout or ""
    except subprocess.TimeoutExpired as exc:
        exit_code = 124
        partial = exc.stdout.decode("utf-8", errors="replace") if isinstance(exc.stdout, bytes) else (exc.stdout or "")
        output = partial + f"\n[TIMEOUT] Command exceeded {args.timeout}s."
    duration = time.monotonic() - start

    git_stat = check_git_diff_stat(cwd)
    report_md = build_report(
        task_id=args.task,
        cmd=args.cmd,
        exit_code=exit_code,
        duration=duration,
        output=output,
        env_label=args.env_label,
        bypass_note=args.bypass_note,
        git_stat=git_stat,
    )
    report_path.write_text(report_md, encoding="utf-8")

    print(output)
    print(f"==> E2E Result: {'PASS' if exit_code == 0 else 'FAIL'} ({duration:.2f}s)")
    print(f"==> Report saved to: {report_path}")
    return exit_code


if __name__ == "__main__":
    sys.exit(main())
