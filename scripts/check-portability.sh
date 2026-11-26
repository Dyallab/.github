#!/usr/bin/env bash
# Portability checks that must pass on both Arch Linux and macOS.
# Usage: bash scripts/check-portability.sh [--strict]
#   --strict  treat warnings as errors.
#
# Escape hatch: append "portability: ok" to a line to silence a warning
# when an OS-specific branch is intentional.
set -eu
set -o pipefail

strict=0
case "${1:-}" in
  --strict) strict=1 ;;
  -h|--help) sed -n '2,7p' "$0"; exit 0 ;;
  "") ;;
  *) echo "unknown option: $1" >&2; exit 2 ;;
esac

command -v git >/dev/null 2>&1 || {
  echo "error: git is required" >&2
  exit 2
}

root=$(git rev-parse --show-toplevel 2>/dev/null) || {
  echo "error: not inside a git repository" >&2
  exit 2
}
cd "$root"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/portability.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM

errors=0
warnings=0

err() {
  errors=$((errors + 1))
  printf 'error: %s\n' "$1" >&2
}

warn() {
  warnings=$((warnings + 1))
  printf 'warn:  %s\n' "$1" >&2
}

git ls-files > "$tmp/files" 2>/dev/null || true
if [ ! -s "$tmp/files" ]; then
  echo "portability: no tracked files"
  exit 0
fi

# 1. CRLF line endings in tracked text files.
if git grep -Il $'\r' -- . > "$tmp/crlf" 2>/dev/null; then
  while IFS= read -r file; do
    err "CRLF line endings: $file (set eol=lf in .gitattributes)"
  done < "$tmp/crlf"
fi

# 2. Paths that collide on case-insensitive filesystems (macOS default).
LC_ALL=C tr 'A-Z' 'a-z' < "$tmp/files" \
  | LC_ALL=C sort \
  | LC_ALL=C uniq -d > "$tmp/case"
while IFS= read -r dup; do
  [ -n "$dup" ] || continue
  err "case collision: more than one tracked path matches '$dup'"
done < "$tmp/case"

# 3. Collect shell scripts by extension or shebang.
: > "$tmp/shell"
while IFS= read -r file; do
  [ -f "$file" ] || continue
  case $file in
    *.sh|*.bash)
      printf '%s\n' "$file" >> "$tmp/shell"
      continue
      ;;
  esac
  first=$(head -n 1 "$file" 2>/dev/null || true)
  case $first in
    '#!'*bash*|'#!'*'/sh'*) printf '%s\n' "$file" >> "$tmp/shell" ;;
  esac
done < "$tmp/files"

# 4. GNU-only flags, bash 4+ features and hardcoded host paths.
check_pattern() {
  target=$1
  label=$2
  pattern=$3
  while IFS= read -r hit; do
    case $hit in
      *"portability: ok"*) continue ;;
    esac
    warn "$target:$hit ($label)"
  done < <(grep -nE "$pattern" "$target" 2>/dev/null || true)
}

while IFS= read -r file; do
  # This checker contains the patterns it looks for.
  case $file in
    check-portability.sh|*/check-portability.sh) continue ;;
  esac
  [ -f "$file" ] || continue

  first=$(head -n 1 "$file" 2>/dev/null || true)
  case $first in
    '#!/bin/bash')
      warn "$file:1: use '#!/usr/bin/env bash' (macOS ships bash 3.2)" ;;
  esac

  check_pattern "$file" "sed -i is not portable" \
    '(^|[^[:alnum:]_])sed[[:space:]][^#]*-i([[:space:]]|$)'
  check_pattern "$file" "sed --in-place is GNU-only" \
    '(^|[^[:alnum:]_])sed[[:space:]][^#]*--in-place'
  check_pattern "$file" "hardcoded Homebrew path" '/opt/homebrew'
  check_pattern "$file" "GNU readlink -f" 'readlink[[:space:]]+-f'
  check_pattern "$file" "GNU stat -c" 'stat[[:space:]]+-c'
  check_pattern "$file" "GNU date -d" 'date[[:space:]]+-d'
  check_pattern "$file" "GNU sha256sum" 'sha256sum'
  check_pattern "$file" "GNU md5sum" 'md5sum'
  check_pattern "$file" "GNU grep -P" 'grep[[:space:]][^|;&]*-P([[:space:]]|$)'
  check_pattern "$file" "GNU xargs -r" 'xargs[[:space:]][^|;&]*-r([[:space:]]|$)'
  check_pattern "$file" "bash 4 mapfile/readarray" \
    '(^|[^[:alnum:]_])(mapfile|readarray)([^[:alnum:]_]|$)'
  check_pattern "$file" "bash 4 case modification" \
    '\$\{[A-Za-z_][A-Za-z0-9_]*(,,|\^\^)\}'
  check_pattern "$file" "bash 4 associative array" 'declare[[:space:]]+-A'
done < "$tmp/shell"

echo "portability: $errors error(s), $warnings warning(s)"
[ "$errors" -eq 0 ] || exit 1
[ "$strict" -eq 0 ] || [ "$warnings" -eq 0 ] || exit 1
exit 0
