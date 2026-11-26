#!/usr/bin/env bash
# Docs gate shared by every stack (wired as DOCS_CMD in each Makefile.stack).
# Checks that need no dependencies beyond bash, git and grep:
#   1. a root README.md exists,
#   2. no tracked markdown file links to a missing relative path.
# External URLs and {{...}} template placeholders are skipped, never resolved.
# Usage: bash scripts/check-docs.sh
set -euo pipefail

root=$(git rev-parse --show-toplevel 2>/dev/null) || {
  echo "docs: error: not inside a git repository" >&2
  exit 2
}
cd "$root"

status=0

if [ ! -f "README.md" ]; then
  printf 'docs: error: missing README.md\n' >&2
  status=1
fi

md_files=$(git ls-files '*.md' 2>/dev/null || true)
if [ -z "$md_files" ]; then
  printf 'docs: no markdown files\n'
  [ "$status" -eq 0 ] || exit 1
  exit 0
fi

tmp=$(mktemp -d "${TMPDIR:-/tmp}/check-docs.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM

printf '%s\n' "$md_files" > "$tmp/md"

while IFS= read -r md; do
  [ -n "$md" ] || continue
  dir=$(dirname "$md")
  grep -oE '\]\([^)]+\)' "$md" 2>/dev/null > "$tmp/links" || true
  while IFS= read -r link; do
    target=${link#']('}
    target=${target%)}
    [ -n "$target" ] || continue
    case $target in
      \#*|http://*|https://*|mailto:*|ftp://*|*://*)
        continue
        ;;
      *'{{'*|*'}}'*)
        continue
        ;;
    esac
    target=${target%%#*}
    target=${target%%\?*}
    [ -n "$target" ] || continue
    case $target in
      /*) candidate="$root$target" ;;
      *) candidate="$dir/$target" ;;
    esac
    if [ ! -e "$candidate" ]; then
      printf 'docs: error: %s links to missing %s\n' "$md" "$target" >&2
      status=1
    fi
  done < "$tmp/links"
done < "$tmp/md"

if [ "$status" -ne 0 ]; then
  exit 1
fi

printf 'docs: ok\n'
