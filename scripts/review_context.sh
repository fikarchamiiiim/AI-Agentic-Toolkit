#!/usr/bin/env bash
set -euo pipefail

# review_context.sh — Collect git diff, changed files, and quick static checks for code review.

usage() {
  cat <<'EOF'
Usage: review_context.sh [base_ref] [--max-diff-lines N]

Gathers changed files, diff statistics, quick hygiene scans, and unified diff
for the code-reviewer skill/sub-agent.

Arguments:
  base_ref           Optional git base ref (e.g., origin/main, development).
                     If omitted, inspects working tree + staged changes against HEAD.
Options:
  --max-diff-lines N Limit unified diff output lines (default: 1500)
  -h, --help         Show this help message
EOF
}

BASE_REF=""
MAX_DIFF_LINES=1500

while [[ $# -gt 0 ]]; do
  case "$1" in
    --max-diff-lines)
      MAX_DIFF_LINES="$2"
      shift 2
      ;;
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
      BASE_REF="$1"
      shift
      ;;
  esac
done

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Error: Not inside a git repository." >&2
  exit 1
fi

BRANCH="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo 'detached')"
echo "================ CODE REVIEW CONTEXT ================"
echo "Repository : $(basename "$(git rev-parse --show-toplevel)")"
echo "Branch     : ${BRANCH}"
if [[ -n "$BASE_REF" ]]; then
  DIFF_RANGE="${BASE_REF}...HEAD"
  echo "Diff Scope : ${DIFF_RANGE}"
else
  DIFF_RANGE="HEAD"
  echo "Diff Scope : Working tree + staged vs HEAD"
fi

echo ""
echo "=== 1. Git Status ==="
git status -s || true

echo ""
echo "=== 2. Diff Stat ==="
if [[ -n "$BASE_REF" ]]; then
  git diff --stat "$DIFF_RANGE" || true
else
  git diff --stat HEAD || true
fi

echo ""
echo "=== 3. Quick Hygiene Scan (Added Lines) ==="
DIFF_CONTENT="$(git diff "$DIFF_RANGE" 2>/dev/null || true)"
ADDED_LINES="$(printf '%s\n' "$DIFF_CONTENT" | grep -E '^\+[^+]' || true)"

scan_pattern() {
  local label="$1"
  local pattern="$2"
  local matches
  matches="$(printf '%s\n' "$ADDED_LINES" | grep -niE "$pattern" | head -n 10 || true)"
  if [[ -n "$matches" ]]; then
    echo "[FLAG] ${label}:"
    printf '%s\n' "$matches"
  fi
}

scan_pattern "Possible Secret / Token" '(api[_-]?key|secret|password|token|private_key)[[:space:]]*[:=][[:space:]]*["'\''][^"'\'']{8,}'
scan_pattern "Leftover Debug Print" '(console\.log\(|fmt\.Print(ln|f)?\(|debugger;|pdb\.set_trace|breakpoint\(\))'
scan_pattern "TODO / FIXME / HACK" '(TODO|FIXME|HACK|XXX|NOCOMMIT)'

echo ""
echo "=== 4. Unified Diff (max ${MAX_DIFF_LINES} lines) ==="
TOTAL_LINES="$(printf '%s\n' "$DIFF_CONTENT" | wc -l | tr -d ' ')"
if [[ "$TOTAL_LINES" -gt "$MAX_DIFF_LINES" ]]; then
  printf '%s\n' "$DIFF_CONTENT" | head -n "$MAX_DIFF_LINES"
  echo ""
  echo "... [truncated: showing ${MAX_DIFF_LINES} of ${TOTAL_LINES} diff lines]"
else
  printf '%s\n' "$DIFF_CONTENT"
fi
