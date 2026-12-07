#!/usr/bin/env bash
set -euo pipefail

# install.sh — Install or sync ai-agentic-toolkit into a target repository or global agent directories.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOOLKIT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

MODE="copy"
DRY_RUN=false
CHECK_ONLY=false
TARGET_REPO=""
INSTALL_GLOBAL=false
TARGETS="agents,claude"

usage() {
  cat <<'EOF'
Usage: install.sh [OPTIONS]

Install or sync ai-agentic-toolkit (AGENTS.md, skills/, agents/, scripts/, templates/)
into a target repository or global AI agent directories.

Options:
  --target <dir>         Target repository root directory
  --global               Install skills globally to ~/.gemini/config/skills and ~/.claude/skills
  --targets <list>       Comma-separated repo mirrors: agents,claude (default: agents,claude)
                         - agents -> .agents/{skills,agents}
                         - claude -> .claude/{skills,agents}
  --mode <copy|symlink>  Copy files or create symlinks (default: copy)
  --check                Check for drift without modifying files (exits non-zero on drift)
  --dry-run              Show what would be done without writing anything
  -h, --help             Show this help message

Examples:
  ./scripts/install.sh --target /path/to/my-repo
  ./scripts/install.sh --target /path/to/my-repo --mode symlink
  ./scripts/install.sh --target /path/to/my-repo --check
  ./scripts/install.sh --global --mode symlink
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --target)
      TARGET_REPO="$2"
      shift 2
      ;;
    --global)
      INSTALL_GLOBAL=true
      shift
      ;;
    --targets)
      TARGETS="$2"
      shift 2
      ;;
    --mode)
      MODE="$2"
      shift 2
      ;;
    --check)
      CHECK_ONLY=true
      shift
      ;;
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Error: Unknown argument: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [[ "$MODE" != "copy" && "$MODE" != "symlink" ]]; then
  echo "Error: --mode must be 'copy' or 'symlink'" >&2
  exit 1
fi

if [[ -z "$TARGET_REPO" && "$INSTALL_GLOBAL" == false ]]; then
  echo "Error: Specify --target <dir> and/or --global" >&2
  usage >&2
  exit 1
fi

DRIFT_COUNT=0

sync_item() {
  local src="$1"
  local dst="$2"

  if [[ "$CHECK_ONLY" == true ]]; then
    if [[ ! -e "$dst" && ! -L "$dst" ]]; then
      echo "[DRIFT] Missing: $dst"
      DRIFT_COUNT=$((DRIFT_COUNT + 1))
      return
    fi
    if [[ -L "$dst" ]]; then
      local link_target
      link_target="$(readlink -f "$dst" || true)"
      local src_real
      src_real="$(readlink -f "$src")"
      if [[ "$link_target" != "$src_real" ]]; then
        echo "[DRIFT] Symlink mismatch: $dst -> $link_target (expected $src_real)"
        DRIFT_COUNT=$((DRIFT_COUNT + 1))
      fi
    elif [[ -d "$src" ]]; then
      if ! diff -qr "$src" "$dst" >/dev/null 2>&1; then
        echo "[DRIFT] Directory differs: $dst"
        DRIFT_COUNT=$((DRIFT_COUNT + 1))
      fi
    else
      if ! diff -q "$src" "$dst" >/dev/null 2>&1; then
        echo "[DRIFT] File differs: $dst"
        DRIFT_COUNT=$((DRIFT_COUNT + 1))
      fi
    fi
    return
  fi

  if [[ "$DRY_RUN" == true ]]; then
    echo "[DRY-RUN] ($MODE) $src -> $dst"
    return
  fi

  mkdir -p "$(dirname "$dst")"
  if [[ "$MODE" == "symlink" ]]; then
    rm -rf "$dst"
    ln -s "$src" "$dst"
    echo "[LINK] $dst -> $src"
  else
    rm -rf "$dst"
    if [[ -d "$src" ]]; then
      cp -R "$src" "$dst"
    else
      cp "$src" "$dst"
    fi
    echo "[COPY] $dst"
  fi
}

install_repo() {
  local repo="$1"
  if [[ ! -d "$repo" ]]; then
    echo "Error: Target directory does not exist: $repo" >&2
    exit 1
  fi
  repo="$(cd "$repo" && pwd)"

  echo "==> Syncing toolkit to repository: $repo (mode=$MODE)"

  # Core root files (skip overwriting existing AGENTS.md unless missing or checking)
  if [[ -f "$repo/AGENTS.md" && "$CHECK_ONLY" == false ]]; then
    echo "[SKIP] $repo/AGENTS.md already exists (delete or update manually to avoid overwriting repo config)"
  else
    sync_item "$TOOLKIT_ROOT/AGENTS.md" "$repo/AGENTS.md"
  fi

  sync_item "$TOOLKIT_ROOT/scripts" "$repo/scripts/ai-toolkit"
  sync_item "$TOOLKIT_ROOT/templates" "$repo/.ai-workspace/templates"

  IFS=',' read -r -a target_list <<< "$TARGETS"
  for t in "${target_list[@]}"; do
    case "$t" in
      agents)
        sync_item "$TOOLKIT_ROOT/skills" "$repo/.agents/skills"
        sync_item "$TOOLKIT_ROOT/agents" "$repo/.agents/agents"
        ;;
      claude)
        sync_item "$TOOLKIT_ROOT/skills" "$repo/.claude/skills"
        sync_item "$TOOLKIT_ROOT/agents" "$repo/.claude/agents"
        ;;
      *)
        echo "Warning: Unknown target '$t' (expected 'agents' or 'claude')" >&2
        ;;
    esac
  done
}

install_global_dirs() {
  echo "==> Syncing skills globally (mode=$MODE)"
  local skill_dir skill_name
  for skill_dir in "$TOOLKIT_ROOT"/skills/*/; do
    skill_name="$(basename "$skill_dir")"
    sync_item "${skill_dir%/}" "$HOME/.gemini/config/skills/$skill_name"
    sync_item "${skill_dir%/}" "$HOME/.claude/skills/$skill_name"
  done
}

if [[ -n "$TARGET_REPO" ]]; then
  install_repo "$TARGET_REPO"
fi

if [[ "$INSTALL_GLOBAL" == true ]]; then
  install_global_dirs
fi

if [[ "$CHECK_ONLY" == true ]]; then
  if [[ "$DRIFT_COUNT" -gt 0 ]]; then
    echo "Result: $DRIFT_COUNT drift(s) detected."
    exit 1
  else
    echo "Result: In sync (0 drifts)."
  fi
else
  echo "Done."
fi
