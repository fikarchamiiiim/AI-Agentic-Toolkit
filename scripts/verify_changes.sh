#!/usr/bin/env bash
set -euo pipefail

# verify_changes.sh — Auto-detect project stack and run format check, build, lint, and unit tests.
# Supports overrides via environment variables: BUILD_CMD, LINT_CMD, TEST_CMD.

usage() {
  cat <<'EOF'
Usage: verify_changes.sh [--dir <path>] [--skip-tests] [--skip-lint]

Auto-detects project stack (Go, Node/TS, Python, Rust, Makefile) and runs build, lint, and unit tests.
Override commands via env vars: BUILD_CMD, LINT_CMD, TEST_CMD.

Options:
  --dir <path>   Project directory to verify (default: current directory)
  --skip-tests   Skip unit test step
  --skip-lint    Skip lint/vet step
  -h, --help     Show this help message
EOF
}

TARGET_DIR="$(pwd)"
SKIP_TESTS=false
SKIP_LINT=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dir)
      TARGET_DIR="$2"
      shift 2
      ;;
    --skip-tests)
      SKIP_TESTS=true
      shift
      ;;
    --skip-lint)
      SKIP_LINT=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Error: Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

cd "$TARGET_DIR"

detect_stack() {
  if [[ -f "go.mod" || -f "go.work" ]]; then
    echo "go"
  elif [[ -f "package.json" ]]; then
    echo "node"
  elif [[ -f "pyproject.toml" || -f "pytest.ini" || -f "setup.py" || -f "requirements.txt" ]]; then
    echo "python"
  elif [[ -f "Cargo.toml" ]]; then
    echo "rust"
  elif [[ -f "Makefile" ]]; then
    echo "make"
  else
    echo "unknown"
  fi
}

STACK="$(detect_stack)"
echo "==> Verifying changes in $(pwd) [detected stack: ${STACK}]"

FAILURES=0
SUMMARY=()

run_step() {
  local label="$1"
  local cmd="$2"
  echo ""
  echo "--- [${label}] ${cmd}"
  if bash -c "$cmd"; then
    SUMMARY+=("PASS | ${label} | ${cmd}")
  else
    SUMMARY+=("FAIL | ${label} | ${cmd}")
    FAILURES=$((FAILURES + 1))
  fi
}

has_npm_script() {
  local script_name="$1"
  if command -v python3 >/dev/null 2>&1; then
    python3 -c '
import json, sys
try:
    with open("package.json", encoding="utf-8") as f:
        data = json.load(f)
    sys.exit(0 if sys.argv[1] in (data.get("scripts") or {}) else 1)
except Exception:
    sys.exit(1)
' "$script_name"
  else
    grep -q "\"${script_name}\"" package.json
  fi
}

# Resolve commands
RESOLVED_FORMAT="${FORMAT_CMD:-}"
RESOLVED_BUILD="${BUILD_CMD:-}"
RESOLVED_LINT="${LINT_CMD:-}"
RESOLVED_TEST="${TEST_CMD:-}"

case "$STACK" in
  go)
    [[ -z "$RESOLVED_FORMAT" ]] && RESOLVED_FORMAT="test -z \"\$(gofmt -l .)\""
    [[ -z "$RESOLVED_BUILD" ]] && RESOLVED_BUILD="go build ./..."
    if [[ -z "$RESOLVED_LINT" ]]; then
      if command -v golangci-lint >/dev/null 2>&1; then
        RESOLVED_LINT="go vet ./... && golangci-lint run ./..."
      else
        RESOLVED_LINT="go vet ./..."
      fi
    fi
    [[ -z "$RESOLVED_TEST" ]] && RESOLVED_TEST="go test -race -count=1 ./..."
    ;;
  node)
    PM="npm"
    if [[ -f "pnpm-lock.yaml" ]] && command -v pnpm >/dev/null 2>&1; then PM="pnpm"
    elif [[ -f "yarn.lock" ]] && command -v yarn >/dev/null 2>&1; then PM="yarn"
    fi
    if [[ -z "$RESOLVED_BUILD" ]] && has_npm_script "build"; then
      RESOLVED_BUILD="${PM} run build"
    fi
    if [[ -z "$RESOLVED_LINT" ]] && has_npm_script "lint"; then
      RESOLVED_LINT="${PM} run lint"
    fi
    if [[ -z "$RESOLVED_TEST" ]] && has_npm_script "test"; then
      RESOLVED_TEST="${PM} test"
    fi
    ;;
  python)
    RUFF_BIN=""
    if command -v ruff >/dev/null 2>&1; then RUFF_BIN="ruff"
    elif [[ -x ".venv/bin/ruff" ]]; then RUFF_BIN=".venv/bin/ruff"
    elif [[ -x "venv/bin/ruff" ]]; then RUFF_BIN="venv/bin/ruff"
    fi

    PYTEST_BIN=""
    if command -v pytest >/dev/null 2>&1; then PYTEST_BIN="pytest"
    elif [[ -x ".venv/bin/pytest" ]]; then PYTEST_BIN=".venv/bin/pytest"
    elif [[ -x "venv/bin/pytest" ]]; then PYTEST_BIN="venv/bin/pytest"
    fi

    if [[ -z "$RESOLVED_FORMAT" && -n "$RUFF_BIN" ]]; then
      RESOLVED_FORMAT="${RUFF_BIN} format --check ."
    fi
    if [[ -z "$RESOLVED_LINT" ]]; then
      if [[ -n "$RUFF_BIN" ]]; then
        RESOLVED_LINT="${RUFF_BIN} check ."
      elif command -v flake8 >/dev/null 2>&1; then
        RESOLVED_LINT="flake8 ."
      fi
    fi
    if [[ -z "$RESOLVED_TEST" ]]; then
      if [[ -n "$PYTEST_BIN" ]]; then
        RESOLVED_TEST="${PYTEST_BIN}"
      elif [[ -d "tests" ]]; then
        RESOLVED_TEST="python3 -m unittest discover -s tests"
      else
        RESOLVED_TEST="python3 -m unittest discover"
      fi
    fi
    ;;
  rust)
    [[ -z "$RESOLVED_FORMAT" ]] && RESOLVED_FORMAT="cargo fmt --check"
    [[ -z "$RESOLVED_BUILD" ]] && RESOLVED_BUILD="cargo check --all-targets"
    [[ -z "$RESOLVED_LINT" ]] && RESOLVED_LINT="cargo clippy --all-targets"
    [[ -z "$RESOLVED_TEST" ]] && RESOLVED_TEST="cargo test"
    ;;
  make)
    [[ -z "$RESOLVED_FORMAT" ]] && grep -q '^fmt:' Makefile && RESOLVED_FORMAT="make fmt"
    [[ -z "$RESOLVED_BUILD" ]] && grep -q '^build:' Makefile && RESOLVED_BUILD="make build"
    [[ -z "$RESOLVED_LINT" ]] && grep -q '^lint:' Makefile && RESOLVED_LINT="make lint"
    [[ -z "$RESOLVED_TEST" ]] && grep -q '^test:' Makefile && RESOLVED_TEST="make test"
    ;;
  unknown)
    echo "Warning: Could not auto-detect stack. Set BUILD_CMD, LINT_CMD, and/or TEST_CMD." >&2
    ;;
esac

if [[ -n "$RESOLVED_FORMAT" ]]; then
  run_step "FORMAT" "$RESOLVED_FORMAT"
else
  SUMMARY+=("SKIP | FORMAT | (no format check detected)")
fi

if [[ -n "$RESOLVED_BUILD" ]]; then
  run_step "BUILD" "$RESOLVED_BUILD"
else
  SUMMARY+=("SKIP | BUILD | (no build command detected)")
fi

if [[ "$SKIP_LINT" == false && -n "$RESOLVED_LINT" ]]; then
  run_step "LINT" "$RESOLVED_LINT"
else
  SUMMARY+=("SKIP | LINT | (skipped or none detected)")
fi

if [[ "$SKIP_TESTS" == false && -n "$RESOLVED_TEST" ]]; then
  run_step "TEST" "$RESOLVED_TEST"
else
  SUMMARY+=("SKIP | TEST | (skipped or none detected)")
fi

echo ""
echo "================ VERIFICATION SUMMARY ================"
for line in "${SUMMARY[@]}"; do
  echo "  $line"
done
echo "======================================================"

if [[ "$FAILURES" -gt 0 ]]; then
  echo "Verification FAILED (${FAILURES} step(s) failed)."
  exit 1
fi

echo "Verification PASSED."
