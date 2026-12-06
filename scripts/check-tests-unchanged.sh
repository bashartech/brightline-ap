#!/usr/bin/env bash
# This cannot catch tests disabled indirectly by helpers, configuration, or runtime-generated behavior.
set -euo pipefail

base_branch=${1:-}
base_ref=${2:-origin/$base_branch}

if [[ -z "$base_branch" ]]; then
  echo "Usage: $0 <base-branch> [base-ref]" >&2
  exit 2
fi

if [[ $# -ge 2 && "$base_ref" != "origin/$base_branch" ]]; then
  echo "Expected base ref origin/$base_branch, got $base_ref" >&2
  exit 2
fi

if ! git rev-parse --verify --quiet "${base_ref}^{commit}" >/dev/null; then
  echo "Base branch ref not found: $base_ref" >&2
  exit 1
fi

if ! git merge-base "$base_ref" HEAD >/dev/null; then
  echo "Cannot compare HEAD with base branch ref: $base_ref" >&2
  exit 1
fi

if ! diff_output=$(git diff --no-ext-diff --unified=0 "$base_ref...HEAD" -- tests/ py/tests/); then
  echo "Could not compare test files with $base_ref" >&2
  exit 1
fi

if [[ "${ALLOW_TEST_CHANGES:-false}" != "true" ]]; then
  has_removed_line=false
  removed_line=''
  while IFS= read -r line; do
    if [[ "$line" == -* && "$line" != ---* ]]; then
      has_removed_line=true
      removed_line=${line:1}
      break
    fi
  done <<< "$diff_output"

  if [[ "$has_removed_line" == "true" ]]; then
    echo "Test changes are not allowed: a line was removed or edited under tests/ or py/tests/." >&2
    echo "First removed line: $removed_line" >&2
    echo "Add the tests-changed label to allow these changes." >&2
    exit 1
  fi
fi

current_file=''
disabled_line=''
while IFS= read -r line; do
  if [[ "$line" == +++\ b/* ]]; then
    current_file=${line#+++ b/}
    continue
  fi

  if [[ "$line" != +* || "$line" == +++* ]]; then
    continue
  fi

  if [[ "$current_file" != tests/* && "$current_file" != py/tests/* ]]; then
    continue
  fi

  added_line=${line:1}
  if [[ "$added_line" =~ \.skip\([[:space:]]* ||
        "$added_line" =~ \.only\([[:space:]]* ||
        "$added_line" =~ \.todo\([[:space:]]* ||
        "$added_line" =~ pytest\.mark\.skip ||
        "$added_line" =~ xfail ||
        "$added_line" =~ ^[[:space:]]*return[[:space:]]*\;?[[:space:]]*(#.*)?$ ]]; then
    disabled_line=$added_line
    break
  fi
done <<< "$diff_output"

if [[ -n "$disabled_line" ]]; then
  echo "A changed test file adds a line that may disable a test:" >&2
  echo "$disabled_line" >&2
  exit 1
fi

echo "Test-change checks passed."
