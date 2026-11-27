#!/usr/bin/env bash
# Validate repo skills: frontmatter and the pinned skills registry.
# Run through `make skills` (part of `make check`).
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
skills_dir="$root/.agents/skills"
lock="$root/skills-lock.json"
status=0

fail() {
  printf 'skills: %s\n' "$*" >&2
  status=1
}

if [ -d "$skills_dir" ]; then
  count=0
  for skill in "$skills_dir"/*/SKILL.md; do
    [ -f "$skill" ] || continue
    count=$((count + 1))
    name=$(basename "$(dirname "$skill")")

    if [ "$(sed -n '1p' "$skill")" != "---" ]; then
      fail "$name: missing frontmatter"
      continue
    fi

    meta=$(awk 'NR == 1 && $0 == "---" { inside = 1; next }
                inside && $0 == "---" { exit }
                inside { print }' "$skill")

    declared=$(printf '%s\n' "$meta" | sed -n 's/^name:[[:space:]]*//p' | head -n 1)
    description=$(printf '%s\n' "$meta" | sed -n 's/^description:[[:space:]]*//p' | head -n 1)

    if [ -z "$declared" ]; then
      fail "$name: missing name"
    elif [ "$declared" != "$name" ]; then
      fail "$name: name '$declared' does not match the folder"
    fi

    if [ -z "$description" ]; then
      fail "$name: missing description"
    elif [ "${#description}" -gt 1024 ]; then
      fail "$name: description is longer than 1024 characters"
    fi
  done
  [ "$count" -gt 0 ] || printf 'skills: no skills in .agents/skills\n'
else
  printf 'skills: no skills directory\n'
fi

if [ ! -f "$lock" ]; then
  fail "missing skills-lock.json"
elif ! command -v jq >/dev/null 2>&1; then
  fail "jq is required to validate skills-lock.json (run 'mise install')"
elif ! jq -e '.version == 2 and (.skills | type == "object")' "$lock" >/dev/null 2>&1; then
  fail "skills-lock.json must be version 2 with a skills object"
else
  while IFS=$'\t' read -r name source commit source_type skill_path computed_hash; do
    [ -n "$name" ] || continue

    [ -n "$source" ] || fail "$name: missing source"
    [ -n "$source_type" ] || fail "$name: missing sourceType"
    [ -n "$skill_path" ] || fail "$name: missing skillPath"

    case $commit in
      '' | *[!0-9a-f]*) fail "$name: commit must be a 40-character hex sha" ;;
      *) [ "${#commit}" -eq 40 ] || fail "$name: commit must be a 40-character hex sha" ;;
    esac

    case $computed_hash in
      '' | *[!0-9a-f]*) fail "$name: computedHash must be a 64-character hex sha" ;;
      *) [ "${#computed_hash}" -eq 64 ] || fail "$name: computedHash must be a 64-character hex sha" ;;
    esac

    case $skill_path in
      */SKILL.md) ;;
      *) fail "$name: skillPath must end with /SKILL.md" ;;
    esac
  done < <(jq -r '.skills | to_entries[] | [.key, (.value.source // ""), (.value.commit // ""), (.value.sourceType // ""), (.value.skillPath // ""), (.value.computedHash // "")] | @tsv' "$lock")
fi

if [ "$status" -ne 0 ]; then
  exit 1
fi

printf 'skills: ok\n'
