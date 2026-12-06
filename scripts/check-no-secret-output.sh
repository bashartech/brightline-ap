#!/usr/bin/env bash
# This same-line scan can miss multiline calls, indirect logging helpers, aliases,
# dynamically assembled names, and secrets that do not use these four words.
set -euo pipefail

script_path=${BASH_SOURCE[0]}
script_dir=${script_path%/*}
if [[ "$script_dir" == "$script_path" ]]; then
  script_dir=.
fi
if ! script_dir=$(cd -- "$script_dir" && pwd); then
  echo "Could not locate the script directory." >&2
  exit 2
fi
repo_root=$(cd -- "$script_dir/.." && pwd) || {
  echo "Could not locate the repository root." >&2
  exit 2
}

directories=(src scripts py/brightline_ap)
for directory in "${directories[@]}"; do
  if [[ ! -d "$repo_root/$directory" ]]; then
    printf 'Required directory missing: %s\n' "$directory" >&2
    exit 2
  fi
done

call_pattern='(^|[^[:alnum:]_])(console\.(log|debug|info|warn|error|trace|table)|((log|logger|logging)\.(debug|info|warn|warning|error|critical|exception|log)))[[:space:]]*\(|(^|[^[:alnum:]_])(print|pprint)[[:space:]]*(\(|[[:space:]]+)|(^|[^[:alnum:]_])(echo|printf)[[:space:]]+|(^|[^[:alnum:]_])(process|sys)\.stdout\.write[[:space:]]*\('
found=0

for directory in "${directories[@]}"; do
  if matches=$(cd -- "$repo_root" && grep -rInEi -- "$call_pattern" "$directory" 2>/dev/null | CALL_PATTERN="$call_pattern" awk '
    {
      content = $0
      sub(/^[^:]*:[0-9]+:/, "", content)
      remaining = content
      while (match(remaining, ENVIRON["CALL_PATTERN"])) {
        arguments = substr(remaining, RSTART + RLENGTH)
        separator = index(arguments, ";")
        if (separator) {
          remaining = substr(arguments, separator + 1)
          arguments = substr(arguments, 1, separator - 1)
        } else {
          remaining = ""
        }
        lower = tolower(arguments)
        if (lower ~ /(^|[^[:alpha:]])(key|token|secret|password)/ || arguments ~ /(Key|Token|Secret|Password)/) {
          print
          matched = 1
          break
        }
      }
    }
    END { exit(matched ? 0 : 1) }
  '); then
    printf 'Potential output issue found:\n%s\n' "$matches" >&2
    found=1
  else
    search_status=$?
    if (( search_status > 1 )); then
      printf 'Could not search required directory: %s\n' "$directory" >&2
      exit 2
    fi
  fi
done

if (( found )); then
  exit 1
fi

echo "Output check passed."
