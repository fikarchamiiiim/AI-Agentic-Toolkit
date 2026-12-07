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
WITH_CLAUDE_MD=false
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
  --with-claude-md       Create CLAUDE.md -> @AGENTS.md bridge if CLAUDE.md is missing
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
    --with-claude-md)
      WITH_CLAUDE_MD=true
      shift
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
      link_target="$(python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' "$dst" 2>/dev/null || readlink -f "$dst" || true)"
      local src_real
      src_real="$(python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' "$src" 2>/dev/null || readlink -f "$src")"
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

  # Core root files (skip overwriting or drift-checking existing customized AGENTS.md)
  if [[ -f "$repo/AGENTS.md" ]]; then
    if [[ "$CHECK_ONLY" == true ]]; then
      echo "[OK] $repo/AGENTS.md exists (per-repo customized)"
    else
      echo "[SKIP] $repo/AGENTS.md already exists (delete or update manually to avoid overwriting repo config)"
    fi
  else
    sync_item "$TOOLKIT_ROOT/AGENTS.md" "$repo/AGENTS.md"
  fi

  if [[ "$WITH_CLAUDE_MD" == true ]]; then
    if [[ -f "$repo/CLAUDE.md" ]]; then
      echo "[SKIP] $repo/CLAUDE.md already exists"
    else
      sync_item "$TOOLKIT_ROOT/templates/CLAUDE.md" "$repo/CLAUDE.md"
    fi
  fi

  local script_file
  for script_file in "$TOOLKIT_ROOT"/scripts/*; do
    [[ -f "$script_file" ]] || continue
    sync_item "$script_file" "$repo/scripts/$(basename "$script_file")"
  done

  local tmpl_file
  for tmpl_file in "$TOOLKIT_ROOT"/templates/*; do
    [[ -f "$tmpl_file" ]] || continue
    sync_item "$tmpl_file" "$repo/.ai-workspace/templates/$(basename "$tmpl_file")"
  done

  IFS=',' read -r -a target_list <<< "$TARGETS"
  local skill_dir agent_file
  for t in "${target_list[@]}"; do
    case "$t" in
      agents)
        for skill_dir in "$TOOLKIT_ROOT"/skills/*/; do
          sync_item "${skill_dir%/}" "$repo/.agents/skills/$(basename "$skill_dir")"
        done
        for agent_file in "$TOOLKIT_ROOT"/agents/*.md; do
          [[ -f "$agent_file" ]] || continue
          sync_item "$agent_file" "$repo/.agents/agents/$(basename "$agent_file")"
        done
        ;;
      claude)
        for skill_dir in "$TOOLKIT_ROOT"/skills/*/; do
          sync_item "${skill_dir%/}" "$repo/.claude/skills/$(basename "$skill_dir")"
        done
        for agent_file in "$TOOLKIT_ROOT"/agents/*.md; do
          [[ -f "$agent_file" ]] || continue
          sync_item "$agent_file" "$repo/.claude/agents/$(basename "$agent_file")"
        done
        ;;
      *)
        echo "Warning: Unknown target '$t' (expected 'agents' or 'claude')" >&2
        ;;
    esac
  done
}

install_global_dirs() {
  echo "==> Syncing skills & agents globally (mode=$MODE)"
  local skill_dir skill_name agent_file
  for skill_dir in "$TOOLKIT_ROOT"/skills/*/; do
    skill_name="$(basename "$skill_dir")"
    sync_item "${skill_dir%/}" "$HOME/.gemini/config/skills/$skill_name"
    sync_item "${skill_dir%/}" "$HOME/.claude/skills/$skill_name"
  done
  for agent_file in "$TOOLKIT_ROOT"/agents/*.md; do
    [[ -f "$agent_file" ]] || continue
    sync_item "$agent_file" "$HOME/.claude/agents/$(basename "$agent_file")"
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
