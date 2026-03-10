#!/usr/bin/env ba#!/usr/bin/env bash
set -euo pipefail

# Build a single markdown bundle with project context for use in ChatGPT or other chat-based LLMs.
#
# Usage:
#   bash scripts/build_context_bundle.sh
#   bash scripts/build_context_bundle.sh path/to/output.md
#
# Optional config files:
#   .llm-context-files   # explicit files, one per line
#   .llm-context-dirs    # directories to scan recursively, one per line
#   .llm-context-ignore  # paths/prefixes to ignore, one per line
#
# Optional environment variables:
#   MAX_BYTES_PER_FILE=50000
#   INCLUDE_GIT_INFO=1
#
# Notes:
# - Missing files/dirs are skipped with warnings.
# - Only likely-text files with allowed extensions are included.
# - Explicit files are always considered first.
# - Output ordering is semantic, not purely alphabetical.

OUTFILE="${1:-LLM_CONTEXT_BUNDLE.md}"
FILES_CONFIG="${FILES_CONFIG:-.llm-context-files}"
DIRS_CONFIG="${DIRS_CONFIG:-.llm-context-dirs}"
IGNORE_CONFIG="${IGNORE_CONFIG:-.llm-context-ignore}"
MAX_BYTES_PER_FILE="${MAX_BYTES_PER_FILE:-50000}"
INCLUDE_GIT_INFO="${INCLUDE_GIT_INFO:-1}"

DEFAULT_DIRS=(
  "context"
  "design"
  "data/dictionaries"
  "prompts"
)

DEFAULT_FILES=(
  "README.md"
  "CLAUDE.md"
  "AGENTS.md"
)

DEFAULT_EXCLUDED_PATHS=(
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
  "analysis"
  "reports"
  "data/raw"
  "data/derived"
)

trim() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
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

allowed_extension() {
  local f="$1"
  case "$f" in
  *.md | *.txt | *.csv | *.tsv | *.yaml | *.yml | *.json | *.toml | *.ini | *.R | *.r | *.Rmd | *.qmd | *.py)
    return 0
    ;;
  *)
    return 1
    ;;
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

path_is_excluded() {
  local path="$1"
  local ex

  for ex in "${DEFAULT_EXCLUDED_PATHS[@]}"; do
    case "$path" in
    "$ex" | "$ex"/* | */"$ex" | */"$ex"/*) return 0 ;;
    esac
  done

  if [[ -f "$IGNORE_CONFIG" ]]; then
    while IFS= read -r ex || [[ -n "$ex" ]]; do
      ex="$(trim "$ex")"
      [[ -z "$ex" ]] && continue
      [[ "$ex" =~ ^# ]] && continue
      case "$path" in
      "$ex" | "$ex"/* | */"$ex" | */"$ex"/*) return 0 ;;
      esac
    done <"$IGNORE_CONFIG"
  fi

  return 1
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

Treat the contents below as the authoritative project context unless files explicitly conflict.
Do not invent project details that are not stated.
If you detect inconsistencies, list them explicitly.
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

  find "$dir" -type f -print | while IFS= read -r f; do
    path_is_excluded "$f" && continue
    allowed_extension "$f" || continue
    is_probably_text "$f" || continue
    printf '%s\n' "$f"
  done
}

assign_sort_key() {
  local f="$1"

  case "$f" in
  README.md) echo "01|$f" ;;
  CLAUDE.md) echo "02|$f" ;;
  AGENTS.md) echo "03|$f" ;;
  context/*) echo "10|$f" ;;
  design/*) echo "20|$f" ;;
  data/dictionaries/*) echo "30|$f" ;;
  prompts/*) echo "40|$f" ;;
  *) echo "99|$f" ;;
  esac
}

deduplicate_preserve_first() {
  awk '!seen[$0]++'
}

sort_semantically() {
  while IFS= read -r f; do
    [[ -z "$f" ]] && continue
    assign_sort_key "$f"
  done | LC_ALL=C sort | cut -d'|' -f2-
}

validate_candidate_files() {
  while IFS= read -r f; do
    [[ -z "$f" ]] && continue

    if path_is_excluded "$f"; then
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
  done
}

main() {
  emit_header

  local tmp_candidates
  local tmp_final
  tmp_candidates="$(mktemp)"
  tmp_final="$(mktemp)"

  {
    collect_explicit_files
    collect_directories | while IFS= read -r dir; do
      dir="$(trim "$dir")"
      [[ -z "$dir" ]] && continue
      collect_files_from_directory "$dir"
    done
  } | validate_candidate_files | deduplicate_preserve_first | sort_semantically >"$tmp_final"

  local included=0
  while IFS= read -r f; do
    [[ -z "$f" ]] && continue
    append_file_list_entry "$f"
    ((included += 1))
  done <"$tmp_final"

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
  done <"$tmp_final"

  rm -f "$tmp_candidates" "$tmp_final"
  echo "Wrote $OUTFILE"
}

main "$@"
