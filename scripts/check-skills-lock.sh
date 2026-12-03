#!/usr/bin/env bash
# check-skills-lock.sh - verify installed skills match the pinned lockfile.
# Each locked skill resolves to an installed SKILL.md whose SHA-256 must
# equal the locked hash (or legacy computedHash). Exits non-zero on drift
# with the exact remediation.
#
# Env: LOCK (default skills-lock.json), DIR (default .agents/skills).
# Needs: jq, sha256sum.
set -uo pipefail

LOCK="${LOCK:-skills-lock.json}"
DIR="${DIR:-.agents/skills}"
failures=0

fail() { echo "::error::$1"; failures=$((failures + 1)); }
warn() { echo "::warning::$1"; }

require_present() {
  local kind="$1" path="$2" hint="$3"
  if [ ! -e "$path" ]; then
    fail "Missing $path. $hint"
    return 1
  fi
}

lock_value() {
  local name="$1" query="$2"
  jq -r --arg n "$name" "$query" "$LOCK"
}

check_required_keys() {
  local name="$1" ok=0
  for key in source skillPath; do
    if ! jq -e --arg n "$name" --arg k "$key" '.skills[$n] | has($k)' "$LOCK" > /dev/null; then
      fail "$LOCK: skill '$name' misses '$key'. Regenerate the lock entry."
      ok=1
    fi
  done
  return "$ok"
}

check_pinned_ref() {
  local name="$1"
  if ! jq -e --arg n "$name" '(.skills[$n].ref // .skills[$n].commit // empty) != ""' "$LOCK" > /dev/null; then
    warn "$LOCK: skill '$name' has no pinned 'ref' (or legacy 'commit'). Pin one."
  fi
}

resolve_skill_file() {
  local name="$1" path="$2"
  local cand
  for cand in "$DIR/$name/SKILL.md" "$DIR/$name" "$DIR/$path/SKILL.md" "$DIR/$path"; do
    if [ -f "$cand" ]; then printf '%s' "$cand"; return 0; fi
  done
  return 1
}

check_hash() {
  local name="$1" file="$2"
  local want
  want="$(lock_value "$name" '.skills[$n].hash // .skills[$n].computedHash // empty')"
  if [ -z "$want" ]; then
    fail "$LOCK: skill '$name' misses 'hash' (or legacy 'computedHash'). Regenerate the lock entry."
    return 1
  fi
  local got
  got="$(sha256sum "$file" | cut -d' ' -f1)"
  if [ "$got" != "$want" ]; then
    fail "Drift in '$name': installed $file does not match the locked hash. Reinstall the skill or update the lock."
    return 1
  fi
}

check_skill() {
  local name="$1"
  local path
  path="$(lock_value "$name" '.skills[$n].skillPath')"
  check_required_keys "$name" || return 0
  check_pinned_ref "$name"
  local file
  if ! file="$(resolve_skill_file "$name" "$path")"; then
    fail "Locked skill '$name' not installed under $DIR (tried '$name' and '$path'). Run the skills installer."
    return 0
  fi
  check_hash "$name" "$file" || true
}

require_present "lockfile" "$LOCK" "Run the skills installer to generate it." || exit 1
require_present "skills dir" "$DIR" "Install skills before checking the lock." || exit 1

while IFS= read -r name; do
  check_skill "$name"
done < <(jq -r '.skills | keys[]' "$LOCK")

if [ "$failures" -eq 0 ]; then
  echo "skills-lock: $DIR matches $LOCK."
else
  echo "$failures lock check(s) failed."
fi
exit "$failures"
