#!/usr/bin/env bash
set -euo pipefail

# pr_context.sh — Gather branch, commits, grouped changed files, and pre-PR safety checks.

usage() {
  cat <<'EOF'
Usage: pr_context.sh [base_branch]

Collects branch metadata, commits ahead of base_branch, changed files grouped by
top-level directory, and runs pre-PR safety checks.

Arguments:
  base_branch   Target base branch (auto-detects development or main if omitted)
Options:
  -h, --help    Show this help message
EOF
}

BASE_BRANCH=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      usage
      exit 0
      ;;
    -*)
      echo "Error: Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
    *)
      BASE_BRANCH="$1"
      shift
      ;;
  esac
done

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Error: Not inside a git repository." >&2
  exit 1
fi

HEAD_BRANCH="$(git rev-parse --abbrev-ref HEAD)"

if [[ -z "$BASE_BRANCH" ]]; then
  for candidate in development main master origin/development origin/main origin/master; do
    if git rev-parse --verify --quiet "$candidate" >/dev/null 2>&1; then
      BASE_BRANCH="$candidate"
      break
    fi
  done
  if [[ -z "$BASE_BRANCH" ]]; then
    echo "Error: Could not auto-detect base branch. Pass [base_branch] explicitly." >&2
    exit 1
  fi
fi

echo "================ PR CONTEXT ================"
echo "Head Branch : ${HEAD_BRANCH}"
echo "Base Branch : ${BASE_BRANCH} (confirm with user before opening PR)"

echo ""
echo "=== 1. Commits Ahead of ${BASE_BRANCH} ==="
git log --oneline "${BASE_BRANCH}..HEAD" || true

echo ""
echo "=== 2. Diff Stat ==="
git diff --stat "${BASE_BRANCH}...HEAD" || true

echo ""
echo "=== 3. Changed Files by Top-Level Directory ==="
CHANGED_FILES="$(git diff --name-only "${BASE_BRANCH}...HEAD" || true)"
if [[ -n "$CHANGED_FILES" ]]; then
  printf '%s\n' "$CHANGED_FILES" | awk -F'/' '{
    dir = (NF > 1) ? $1 : "(root)";
    files[dir] = files[dir] "\n  - " $0;
  } END {
    for (d in files) {
      print "[" d "]" files[d];
    }
  }' | sort
else
  echo "(no committed differences vs ${BASE_BRANCH})"
fi

echo ""
echo "=== 4. Pre-PR Safety Checks ==="
WARNINGS=0

if [[ -n "$(git status -s)" ]]; then
  echo "[WARN] Working tree has uncommitted changes:"
  git status -s
  WARNINGS=$((WARNINGS + 1))
fi

if printf '%s\n' "$CHANGED_FILES" | grep -qE '^\.ai-workspace/'; then
  echo "[WARN] .ai-workspace/ files are included in branch diff — remove before merging!"
  WARNINGS=$((WARNINGS + 1))
fi

ADDED_LINES="$(git diff "${BASE_BRANCH}...HEAD" | grep -E '^\+[^+]' || true)"
if printf '%s\n' "$ADDED_LINES" | grep -qiE '(api[_-]?key|secret|password|token|private_key)[[:space:]]*[:=][[:space:]]*["'\''][^"'\'']{8,}'; then
  echo "[WARN] Possible hardcoded secret detected in diff!"
  WARNINGS=$((WARNINGS + 1))
fi

if printf '%s\n' "$ADDED_LINES" | grep -qiE '(NOCOMMIT|DO NOT MERGE|TEMP BYPASS)'; then
  echo "[WARN] Temporary marker (NOCOMMIT / DO NOT MERGE / TEMP BYPASS) found in diff!"
  WARNINGS=$((WARNINGS + 1))
fi

if printf '%s\n' "$ADDED_LINES" | grep -qE '(console\.log\(|fmt\.Print(ln|f)?\(|debugger;|pdb\.set_trace|breakpoint\(\))'; then
  echo "[WARN] Possible leftover debug statement found in diff!"
  WARNINGS=$((WARNINGS + 1))
fi

if printf '%s\n' "$ADDED_LINES" | grep -qiE '(TODO|FIXME|HACK|XXX)'; then
  echo "[WARN] TODO/FIXME/HACK marker found in added lines."
  WARNINGS=$((WARNINGS + 1))
fi

if [[ "$WARNINGS" -eq 0 ]]; then
  echo "[OK] No pre-PR safety warnings detected."
fi
