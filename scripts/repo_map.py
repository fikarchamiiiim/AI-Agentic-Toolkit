#!/usr/bin/env python3
"""
repo_map.py — Generate a compact repository map (tree, language breakdown, key entrypoints).
Zero external dependencies (Python 3 stdlib only).
"""

import argparse
import os
import sys
from collections import Counter
from pathlib import Path

IGNORED_DIRS = {
    ".git",
    ".hg",
    ".svn",
    ".ai-workspace",
    ".idea",
    ".vscode",
    "node_modules",
    "vendor",
    ".venv",
    "venv",
    "__pycache__",
    "dist",
    "build",
    "target",
    ".next",
    ".nuxt",
    "coverage",
}

KEY_FILES = {
    "AGENTS.md",
    "README.md",
    "Makefile",
    "Dockerfile",
    "docker-compose.yml",
    "docker-compose.yaml",
    "go.mod",
    "go.work",
    "package.json",
    "tsconfig.json",
    "pyproject.toml",
    "requirements.txt",
    "Cargo.toml",
    "pom.xml",
    "build.gradle",
}

EXT_TO_LANG = {
    ".go": "Go",
    ".ts": "TypeScript",
    ".tsx": "TypeScript",
    ".js": "JavaScript",
    ".jsx": "JavaScript",
    ".py": "Python",
    ".rs": "Rust",
    ".java": "Java",
    ".kt": "Kotlin",
    ".rb": "Ruby",
    ".php": "PHP",
    ".cs": "C#",
    ".cpp": "C++",
    ".c": "C",
    ".sh": "Shell",
    ".sql": "SQL",
    ".yaml": "YAML",
    ".yml": "YAML",
    ".json": "JSON",
    ".md": "Markdown",
    ".proto": "Protobuf",
}


def scan_repo(root: Path, max_depth: int, max_entries: int) -> None:
    lang_counts: Counter[str] = Counter()
    found_key_files: list[str] = []
    tree_lines: list[str] = [f"{root.name}/"]
    total_files = 0
    total_dirs = 0

    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = sorted(d for d in dirnames if d not in IGNORED_DIRS)
        rel_dir = Path(dirpath).relative_to(root)
        depth = 0 if rel_dir == Path(".") else len(rel_dir.parts)

        for fname in sorted(filenames):
            total_files += 1
            ext = Path(fname).suffix.lower()
            if ext in EXT_TO_LANG:
                lang_counts[EXT_TO_LANG[ext]] += 1
            if fname in KEY_FILES and depth <= 2:
                rel_file = fname if rel_dir == Path(".") else str(rel_dir / fname)
                found_key_files.append(rel_file)

        if depth > 0 and depth <= max_depth and len(tree_lines) < max_entries:
            indent = "  " * (depth - 1)
            tree_lines.append(f"{indent}├── {rel_dir.name}/")
            total_dirs += 1

        if depth < max_depth:
            for fname in sorted(filenames):
                if len(tree_lines) >= max_entries:
                    break
                indent = "  " * depth
                tree_lines.append(f"{indent}├── {fname}")

    print(f"================ REPO MAP: {root.name} ================")
    print(f"Path        : {root}")
    print(f"Total Files : {total_files}")

    print("\n=== 1. Language Breakdown (Top 10) ===")
    if lang_counts:
        for lang, count in lang_counts.most_common(10):
            print(f"  {lang:<12} : {count} file(s)")
    else:
        print("  (no recognized source files)")

    print("\n=== 2. Key Config & Entrypoint Files ===")
    if found_key_files:
        for kf in sorted(found_key_files):
            print(f"  - {kf}")
    else:
        print("  (none detected at depth <= 2)")

    print(f"\n=== 3. Directory Tree (depth <= {max_depth}) ===")
    for line in tree_lines:
        print(line)
    if len(tree_lines) >= max_entries:
        print(f"  ... [truncated at {max_entries} entries; use --max-entries to expand]")


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Generate a compact overview map of a repository or subdirectory."
    )
    parser.add_argument(
        "path",
        nargs="?",
        default=".",
        help="Target directory to map (default: current directory)",
    )
    parser.add_argument(
        "--depth",
        type=int,
        default=3,
        help="Maximum directory tree depth (default: 3)",
    )
    parser.add_argument(
        "--max-entries",
        type=int,
        default=120,
        help="Maximum tree entries to print (default: 120)",
    )
    args = parser.parse_args()

    target = Path(args.path).resolve()
    if not target.is_dir():
        print(f"Error: Not a directory: {target}", file=sys.stderr)
        return 1

    scan_repo(target, args.depth, args.max_entries)
    return 0


if __name__ == "__main__":
    sys.exit(main())
