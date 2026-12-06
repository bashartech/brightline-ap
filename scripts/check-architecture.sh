#!/usr/bin/env bash
# Text searches cannot prove behavior; aliases, indirect or dynamically assembled calls,
# multiline syntax, and equivalent APIs written in unfamiliar forms may escape detection.
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || {
  echo "Could not locate the script directory." >&2
  exit 2
}
repo_root=$(cd -- "$script_dir/.." && pwd) || {
  echo "Could not locate the repository root." >&2
  exit 2
}
cd -- "$repo_root" || exit 2

directories=(src scripts py/brightline_ap)
for directory in "${directories[@]}"; do
  if [[ ! -d "$directory" ]]; then
    printf 'Required directory missing: %s\n' "$directory" >&2
    exit 2
  fi
done

violations=0
scan_rule() {
  local rule=$1 pattern=$2
  shift 2
  local matches status entry file rest line permitted allowed

  if matches=$(grep -RInE --binary-files=without-match --include='*.ts' --include='*.js' --include='*.py' -- "$pattern" "${directories[@]}" 2>&1); then
    status=0
  else
    status=$?
  fi
  if (( status > 1 )); then
    printf 'Rule %s search failed: %s\n' "$rule" "$matches" >&2
    return 2
  fi
  (( status == 1 )) && return 0

  while IFS= read -r entry; do
    file=${entry%%:*}
    rest=${entry#*:}
    line=${rest%%:*}
    allowed=false
    for permitted in "$@"; do
      if [[ "$file" == "$permitted" ]]; then
        allowed=true
        break
      fi
    done
    if [[ "$allowed" == false ]]; then
      printf 'Rule %s violation: %s:%s\n' "$rule" "$file" "$line" >&2
      violations=1
    fi
  done <<< "$matches"
}

# Rule 1: direct network request APIs stay in the two AP client modules.
scan_rule 1 '(^|[^[:alnum:]_])(fetch|axios\.(get|post|put|patch|delete|request)|httpx\.(get|post|put|patch|delete|request)|requests\.(get|post|put|patch|delete|request)|aiohttp\.ClientSession)[[:space:]]*\(' \
  src/ap-client.ts py/brightline_ap/api_client.py || exit $?

# Rule 2: only clients and the authenticated practice server read the API key.
scan_rule 2 'AP_API_KEY' \
  src/ap-client.ts py/brightline_ap/api_client.py scripts/ap-api.ts || exit $?

# Rule 3: date construction/arithmetic stays in the date modules; schemas may validate dates.
scan_rule 3 '(new[[:space:]]+Date[[:space:]]*\(|Date\.parse[[:space:]]*\(|setUTC(Date|Month|FullYear)[[:space:]]*\(|timedelta[[:space:]]*\(|relativedelta[[:space:]]*\(|date\.fromisoformat[[:space:]]*\()' \
  src/due-date.ts src/schemas.ts py/brightline_ap/due_date.py || exit $?

# Rule 4: application code does not write files; read APIs are not matched.
scan_rule 4 '(writeFile(Sync)?[[:space:]]*\(|write_text[[:space:]]*\(|write_bytes[[:space:]]*\(|createWriteStream[[:space:]]*\(|open[[:space:]]*\([^)]*,[[:space:]]*["\x27][wax+])' || exit $?

# Rule 5: TypeScript must not import Python modules or reverse the source-to-script boundary.
scan_rule 5 'from[[:space:]]+["\x27][^"\x27]*(\.\./|\.py["\x27])' \
  scripts/ap-api.ts || exit $?
# Python must not import TypeScript source or scripts.
scan_rule 5 '^[[:space:]]*(from|import)[[:space:]]+(src|scripts)(\.|[[:space:]]|$)|^[[:space:]]*from[[:space:]]+["\x27][^"\x27]*\.ts["\x27]' || exit $?

if (( violations )); then
  exit 1
fi
echo "Architecture check passed."
