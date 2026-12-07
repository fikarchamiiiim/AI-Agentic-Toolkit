#!/usr/bin/env bash
set -euo pipefail

# test_coverage.sh — Auto-detect stack and run unit tests with coverage output.

usage() {
  cat <<'EOF'
Usage: test_coverage.sh [target_path] [--dir <project_dir>]

Auto-detects project stack (Go, Node/TS, Python, Rust) and runs unit tests with coverage.
Override via TEST_COV_CMD environment variable.

Options:
  --dir <project_dir>  Project root directory (default: current directory)
  -h, --help           Show this help message
EOF
}

PROJECT_DIR="$(pwd)"
TARGET_PATH=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dir)
      PROJECT_DIR="$2"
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
      TARGET_PATH="$1"
      shift
      ;;
  esac
done

cd "$PROJECT_DIR"

if [[ -n "${TEST_COV_CMD:-}" ]]; then
  echo "==> Running custom TEST_COV_CMD: ${TEST_COV_CMD}"
  exec bash -c "${TEST_COV_CMD}"
fi

if [[ -f "go.mod" || -f "go.work" ]]; then
  PKG="${TARGET_PATH:-./...}"
  echo "==> [Go] Running unit tests with coverage on ${PKG}"
  go test -race -cover -count=1 "$PKG"
elif [[ -f "package.json" ]]; then
  PM="npm"
  if [[ -f "pnpm-lock.yaml" ]] && command -v pnpm >/dev/null 2>&1; then PM="pnpm"
  elif [[ -f "yarn.lock" ]] && command -v yarn >/dev/null 2>&1; then PM="yarn"
  fi
  echo "==> [Node] Running unit tests with coverage (${PM})"
  if grep -q '"test:cov"' package.json; then
    "${PM}" run test:cov -- ${TARGET_PATH:+"$TARGET_PATH"}
  else
    "${PM}" test -- --coverage ${TARGET_PATH:+"$TARGET_PATH"}
  fi
elif [[ -f "pyproject.toml" || -f "pytest.ini" || -f "setup.py" || -f "requirements.txt" ]]; then
  TARGET="${TARGET_PATH:-.}"
  echo "==> [Python] Running unit tests with coverage on ${TARGET}"
  PYTEST_BIN=""
  PY_BIN="python3"
  if command -v pytest >/dev/null 2>&1; then PYTEST_BIN="pytest"
  elif [[ -x ".venv/bin/pytest" ]]; then PYTEST_BIN=".venv/bin/pytest"; PY_BIN=".venv/bin/python"
  elif [[ -x "venv/bin/pytest" ]]; then PYTEST_BIN="venv/bin/pytest"; PY_BIN="venv/bin/python"
  fi
  if [[ -n "$PYTEST_BIN" ]]; then
    if "$PY_BIN" -c "import pytest_cov" >/dev/null 2>&1; then
      "$PYTEST_BIN" --cov=. --cov-report=term-missing "$TARGET"
    else
      "$PYTEST_BIN" "$TARGET"
    fi
  else
    python3 -m unittest discover
  fi
elif [[ -f "Cargo.toml" ]]; then
  echo "==> [Rust] Running cargo test"
  if command -v cargo-tarpaulin >/dev/null 2>&1; then
    cargo tarpaulin
  else
    cargo test ${TARGET_PATH:+"$TARGET_PATH"}
  fi
else
  echo "Error: Could not auto-detect stack in $(pwd). Set TEST_COV_CMD to override." >&2
  exit 1
fi
