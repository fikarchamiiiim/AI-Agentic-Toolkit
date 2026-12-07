#!/usr/bin/env bash
set -euo pipefail

# init_task.sh — Scaffold .ai-workspace/tasks/<TASK-ID>/ from templates.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() {
  cat <<'EOF'
Usage: init_task.sh <TASK-ID> [--workspace <dir>] [--force]

Scaffolds .ai-workspace/tasks/<TASK-ID>/ with task.md, plan.md, e2e_report.md, and pr-desc.md.

Options:
  --workspace <dir>  Target workspace root (default: current working directory)
  --force            Overwrite existing files in the task directory
  -h, --help         Show this help message
EOF
}

TASK_ID=""
WORKSPACE_DIR="$(pwd)"
FORCE=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --workspace)
      WORKSPACE_DIR="$2"
      shift 2
      ;;
    --force)
      FORCE=true
      shift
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
      if [[ -z "$TASK_ID" ]]; then
        TASK_ID="$1"
      else
        echo "Error: Unexpected argument: $1" >&2
        exit 1
      fi
      shift
      ;;
  esac
done

if [[ -z "$TASK_ID" ]]; then
  echo "Error: <TASK-ID> is required." >&2
  usage >&2
  exit 1
fi

# Sanitize task ID check
if [[ ! "$TASK_ID" =~ ^[A-Za-z0-9._-]+$ ]]; then
  echo "Error: TASK-ID must contain only letters, digits, '.', '_', or '-'." >&2
  exit 1
fi

# Locate templates directory (local repo override first, then toolkit root)
TEMPLATES_DIR=""
if [[ -d "${WORKSPACE_DIR}/.ai-workspace/templates" ]]; then
  TEMPLATES_DIR="${WORKSPACE_DIR}/.ai-workspace/templates"
elif [[ -d "${SCRIPT_DIR}/../templates" ]]; then
  TEMPLATES_DIR="$(cd "${SCRIPT_DIR}/../templates" && pwd)"
else
  echo "Error: Could not locate templates/ directory." >&2
  exit 1
fi

TASK_DIR="${WORKSPACE_DIR}/.ai-workspace/tasks/${TASK_ID}"
mkdir -p "$TASK_DIR"

TODAY="$(date +%Y-%m-%d)"

render_template() {
  local name="$1"
  local src="${TEMPLATES_DIR}/${name}"
  local dst="${TASK_DIR}/${name}"

  if [[ ! -f "$src" ]]; then
    echo "[WARN] Template missing: $src" >&2
    return
  fi

  if [[ -f "$dst" && "$FORCE" == false ]]; then
    echo "[SKIP] Already exists: $dst"
    return
  fi

  sed -e "s/{{TASK_ID}}/${TASK_ID}/g" -e "s/{{DATE}}/${TODAY}/g" "$src" > "$dst"
  echo "[CREATE] $dst"
}

echo "==> Initializing task workspace: $TASK_DIR"
render_template "task.md"
render_template "plan.md"
render_template "e2e_report.md"
render_template "pr-desc.md"

echo "Done. Next step: fill in ${TASK_DIR}/task.md and ${TASK_DIR}/plan.md."
