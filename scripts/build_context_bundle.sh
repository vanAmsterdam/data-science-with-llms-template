#!/usr/bin/env bash
set -euo pipefail

# Build a single LLM_CONTEXT_BUNDLE.md file from context-relevant files.
#
# Usage:
#   scripts/build_context_bundle.sh
#   scripts/build_context_bundle.sh path/to/output.md
#
# Behavior:
#   1. Include explicit files from .llm-context-files (optional)
#   2. Include files recursively from directories in .llm-context-dirs (optional)
#   3. If no directory config exists, use built-in default directories
#
# Optional config files:
#
#   .llm-context-files
#     - one file path per line
#     - blank lines and # comments ignored
#
#   .llm-context-dirs
#     - one directory path per line
#     - blank lines and # comments ignored
#
# Optional environment variables:
#   MAX_BYTES_PER_FILE=50000
#   INCLUDE_GIT_INFO=1
#   SORT_FILES=1
#
# Notes:
# - Missing files/dirs are skipped with warnings
# - Only text-like files with allowed extensions are included
# - Certain directories are always excluded

OUTFILE="${1:-LLM_CONTEXT_BUNDLE.md}"
FILES_CONFIG="${FILES_CONFIG:-.llm-context-files}"
DIRS_CONFIG="${DIRS_CONFIG:-.llm-context-dirs}"
MAX_BYTES_PER_FILE="${MAX_BYTES_PER_FILE:-50000}"
INCLUDE_GIT_INFO="${INCLUDE_GIT_INFO:-1}"
SORT_FILES="${SORT_FILES:-1}"

DEFAULT_DIRS=(
  "context"
  "design"
  "prompts"
  "data/dictionaries"
)

DEFAULT_FILES=(
  "README.md"
  "CLAUDE.md"
  "AGENTS.md"
)

EXCLUDED_DIRS=(
  ".git"
  ".github"
  ".venv"
  "venv"
  "__pycache__"
  ".pytest_cache"
  ".mypy_cache"
  ".quarto"
  ".Rproj.user"
  "node_modules"
  "dist"
  "build"
  "target"
  "tmp"
  "temp"
  "scratch"
  "analysis/outputs"
  "reports/figures"
  "reports/slides"
  "data/raw"
  "data/derived"
)

trim() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

allowed_extension() {
  local f="$1"
  case "$f" in
  *.md | *.txt | *.csv | *.tsv | *.yaml | *.yml | *.json | *.R | *.r | *.qmd) return 0 ;;
  *) return 1 ;;
  esac
}

is_probably_text() {
  local f="$1"
  if command -v file >/dev/null 2>&1; then
    file --brief --mime "$f" | grep -qiE 'text|json|xml|csv'
  else
    return 0
  fi
}

contains_excluded_dir() {
  local path="$1"
  for ex in "${EXCLUDED_DIRS[@]}"; do
    case "$path" in
    "$ex" | "$ex"/* | */"$ex" | */"$ex"/*) return 0 ;;
    esac
  done
  return 1
}

read_config_lines() {
  local cfg="$1"
  [[ -f "$cfg" ]] || return 0

  while IFS= read -r line || [[ -n "$line" ]]; do
    line="$(trim "$line")"
    [[ -z "$line" ]] && continue
    [[ "$line" =~ ^# ]] && continue
    printf '%s\n' "$line"
  done <"$cfg"
}

emit_header() {
  {
    echo "# LLM Context Bundle"
    echo
    echo "_Generated on: $(date '+%Y-%m-%d %H:%M:%S %Z')_"
    echo
    echo "_Repository root: $(pwd)_"
    echo
    if [[ "$INCLUDE_GIT_INFO" == "1" ]] && git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
      echo "_Git branch: $(git rev-parse --abbrev-ref HEAD)_"
      echo
      echo "_Git commit: $(git rev-parse --short HEAD)_"
      echo
    fi
    cat <<'EOF'
## Instructions to the LLM

Treat the contents below as the authoritative project context unless they explicitly conflict.
Do not invent project details that are not stated.
If you detect inconsistencies between files, list them explicitly.
Distinguish:
- final decisions
- provisional assumptions
- open questions
EOF
    echo
    echo "---"
    echo
    echo "## Included files"
    echo
  } >"$OUTFILE"
}

append_file_list_entry() {
  local f="$1"
  echo "- $f" >>"$OUTFILE"
}

append_file_contents() {
  local f="$1"
  local size
  size=$(wc -c <"$f" | tr -d ' ')

  {
    echo
    echo "---"
    echo
    echo "## FILE: $f"
    echo
    echo '```'
    if ((size > MAX_BYTES_PER_FILE)); then
      echo "[Truncated to first ${MAX_BYTES_PER_FILE} bytes from original size ${size} bytes]"
      echo
      head -c "$MAX_BYTES_PER_FILE" "$f"
      echo
    else
      cat "$f"
      echo
    fi
    echo '```'
    echo
  } >>"$OUTFILE"
}

collect_explicit_files() {
  local f
  for f in "${DEFAULT_FILES[@]}"; do
    printf '%s\n' "$f"
  done

  read_config_lines "$FILES_CONFIG"
}

collect_directories() {
  if [[ -f "$DIRS_CONFIG" ]]; then
    read_config_lines "$DIRS_CONFIG"
  else
    local d
    for d in "${DEFAULT_DIRS[@]}"; do
      printf '%s\n' "$d"
    done
  fi
}

collect_files_from_directory() {
  local dir="$1"

  if [[ ! -d "$dir" ]]; then
    echo "Warning: missing directory, skipped: $dir" >&2
    return 0
  fi

  find "$dir" -type f | while IFS= read -r f; do
    if contains_excluded_dir "$f"; then
      continue
    fi
    if ! allowed_extension "$f"; then
      continue
    fi
    if ! is_probably_text "$f"; then
      continue
    fi
    printf '%s\n' "$f"
  done
}

deduplicate_and_optionally_sort() {
  if [[ "$SORT_FILES" == "1" ]]; then
    awk '!seen[$0]++' | LC_ALL=C sort
  else
    awk '!seen[$0]++'
  fi
}

main() {
  emit_header

  local tmpfile
  tmpfile="$(mktemp)"

  {
    collect_explicit_files
    collect_directories | while IFS= read -r dir; do
      dir="$(trim "$dir")"
      [[ -z "$dir" ]] && continue
      collect_files_from_directory "$dir"
    done
  } | while IFS= read -r f; do
    [[ -z "$f" ]] && continue

    if contains_excluded_dir "$f"; then
      echo "Warning: excluded path, skipped: $f" >&2
      continue
    fi

    if [[ ! -f "$f" ]]; then
      echo "Warning: missing file, skipped: $f" >&2
      continue
    fi

    if ! allowed_extension "$f"; then
      echo "Warning: unsupported extension, skipped: $f" >&2
      continue
    fi

    if ! is_probably_text "$f"; then
      echo "Warning: non-text file, skipped: $f" >&2
      continue
    fi

    printf '%s\n' "$f"
  done | deduplicate_and_optionally_sort >"$tmpfile"

  local included=0
  while IFS= read -r f; do
    [[ -z "$f" ]] && continue
    append_file_list_entry "$f"
    ((included += 1))
  done <"$tmpfile"

  {
    echo
    echo "---"
    echo
    echo "Included: $included"
    echo
  } >>"$OUTFILE"

  while IFS= read -r f; do
    [[ -z "$f" ]] && continue
    append_file_contents "$f"
  done <"$tmpfile"

  rm -f "$tmpfile"
  echo "Wrote $OUTFILE"
}

main "$@"
