#!/usr/bin/env bash
set -euo pipefail

# collect_diag.sh — Collect sanitized diagnostic context (git, runtimes, error logs) for debugging.

usage() {
  cat <<'EOF'
Usage: collect_diag.sh [log_file] [--lines N]

Captures repository state, recent commits, installed toolchain versions, and
filtered/redacted error lines from an optional log file.

Arguments:
  log_file     Optional path to a log file to inspect
Options:
  --lines N    Number of trailing log lines to scan (default: 200)
  -h, --help   Show this help message
EOF
}

LOG_FILE=""
TAIL_LINES=200

while [[ $# -gt 0 ]]; do
  case "$1" in
    --lines)
      TAIL_LINES="$2"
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
      LOG_FILE="$1"
      shift
      ;;
  esac
done

redact_stream() {
  python3 -c '
import re, sys

PATTERNS = [
    (re.compile(r"(Bearer\s+)[A-Za-z0-9._-]+", re.IGNORECASE), r"\1<REDACTED>"),
    (re.compile(r"((?:api[_-]?key|secret|password|passwd|token|authorization)\s*[:=]\s*)[^\s\"'\'',;]+", re.IGNORECASE), r"\1<REDACTED>"),
    (re.compile(r"(postgres(?:ql)?://[^:]+:)[^@]+(@)", re.IGNORECASE), r"\1<REDACTED>\2"),
    (re.compile(r"(mysql://[^:]+:)[^@]+(@)", re.IGNORECASE), r"\1<REDACTED>\2"),
    (re.compile(r"(redis://[^:]*:)[^@]+(@)", re.IGNORECASE), r"\1<REDACTED>\2"),
]

for line in sys.stdin:
    for pat, repl in PATTERNS:
        line = pat.sub(repl, line)
    sys.stdout.write(line)
'
}

echo "================ DIAGNOSTIC BUNDLE ================"
echo "Timestamp : $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "Directory : $(pwd)"
echo "OS        : $(uname -srm)"

echo ""
echo "=== 1. Toolchain Versions ==="
for tool in git go node npm python3 rustc cargo docker; do
  if command -v "$tool" >/dev/null 2>&1; then
    if [[ "$tool" == "go" ]]; then
      ver="$(go version 2>&1 | head -n 1 || true)"
    else
      ver="$("$tool" --version 2>&1 | head -n 1 || true)"
    fi
    printf "  %-8s : %s\n" "$tool" "$ver"
  fi
done

echo ""
echo "=== 2. Git State ==="
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Branch : $(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo 'detached')"
  echo "Commit : $(git rev-parse --short HEAD 2>/dev/null || echo 'none')"
  echo "Dirty  :"
  git status -s || true
  echo ""
  echo "Recent Commits:"
  git log -n 5 --oneline || true
else
  echo "(not a git repository)"
fi

if [[ -n "$LOG_FILE" ]]; then
  echo ""
  echo "=== 3. Redacted Log Errors (${LOG_FILE}, last ${TAIL_LINES} lines) ==="
  if [[ ! -f "$LOG_FILE" ]]; then
    echo "Error: Log file not found: $LOG_FILE" >&2
    exit 1
  fi
  tail -n "$TAIL_LINES" "$LOG_FILE" \
    | grep -niE '(error|err|fail|panic|exception|traceback|fatal|timeout|refused)' \
    | redact_stream || echo "(no error lines matched in last ${TAIL_LINES} lines)"
fi

echo ""
echo "================ END DIAGNOSTIC BUNDLE ================"
