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

# Resolve commands
RESOLVED_BUILD="${BUILD_CMD:-}"
RESOLVED_LINT="${LINT_CMD:-}"
RESOLVED_TEST="${TEST_CMD:-}"

case "$STACK" in
  go)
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
    if [[ -z "$RESOLVED_BUILD" ]] && grep -q '"build"' package.json; then
      RESOLVED_BUILD="${PM} run build"
    fi
    if [[ -z "$RESOLVED_LINT" ]] && grep -q '"lint"' package.json; then
      RESOLVED_LINT="${PM} run lint"
    fi
    if [[ -z "$RESOLVED_TEST" ]] && grep -q '"test"' package.json; then
      RESOLVED_TEST="${PM} test"
    fi
    ;;
  python)
    if [[ -z "$RESOLVED_LINT" ]]; then
      if command -v ruff >/dev/null 2>&1; then
        RESOLVED_LINT="ruff check ."
      elif command -v flake8 >/dev/null 2>&1; then
        RESOLVED_LINT="flake8 ."
      fi
    fi
    if [[ -z "$RESOLVED_TEST" ]]; then
      if command -v pytest >/dev/null 2>&1; then
        RESOLVED_TEST="pytest"
      else
        RESOLVED_TEST="python3 -m unittest discover"
      fi
    fi
    ;;
  rust)
    [[ -z "$RESOLVED_BUILD" ]] && RESOLVED_BUILD="cargo check --all-targets"
    [[ -z "$RESOLVED_LINT" ]] && RESOLVED_LINT="cargo clippy --all-targets"
    [[ -z "$RESOLVED_TEST" ]] && RESOLVED_TEST="cargo test"
    ;;
  make)
    [[ -z "$RESOLVED_BUILD" ]] && grep -q '^build:' Makefile && RESOLVED_BUILD="make build"
    [[ -z "$RESOLVED_LINT" ]] && grep -q '^lint:' Makefile && RESOLVED_LINT="make lint"
    [[ -z "$RESOLVED_TEST" ]] && grep -q '^test:' Makefile && RESOLVED_TEST="make test"
    ;;
  unknown)
    echo "Warning: Could not auto-detect stack. Set BUILD_CMD, LINT_CMD, and/or TEST_CMD." >&2
    ;;
esac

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
