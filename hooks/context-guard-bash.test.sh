#!/usr/bin/env bash
set -euo pipefail
hook=$(dirname "$0")/context-guard-bash.sh
if [[ $# -eq 1 ]]; then hook=$1; fi
check() {
  local result
  result=$(jq -n --arg command "$2" '{tool_input:{command:$command}}' | bash "$hook" | jq -r '.hookSpecificOutput.permissionDecision')
  if [[ "${result:-allow}" != "$1" ]]; then
    printf 'Expected %s for %s\n' "$1" "$2" >&2
    exit 1
  fi
}
check allow 'set -eo pipefail; head -n 2 result'
check allow 'set -e; printf ok'
check allow 'set +e; env -u NODE_ENV true'
check allow 'env -u GH_TOKEN -u GITHUB_TOKEN git status --short'
check allow 'git show-ref --verify --quiet refs/heads/main'
check allow 'git diff --quiet -- readme'
check deny 'set'
check deny 'set -o'
check deny 'env -u NODE_ENV'
check deny 'printenv'
check deny 'set -e; npm test'
check deny 'set -eo pipefail; env -u NODE_ENV npm run build'
check deny 'env -u GH_TOKEN -u GITHUB_TOKEN gh pr view 12'
check deny 'git show-ref --verify --quiet refs/heads/main; git diff'
check deny 'git diff --quiet; git show HEAD'
check deny 'git diff --check'
check deny 'git show HEAD'
check deny 'set -e; tail -n 500 file'
check allow 'env -u NODE_ENV npm run build 2>&1 | tail -n 15'
check deny 'set -o pipefail; npm test'
check deny 'set -x; echo hello'
check deny 'env -u NODE_ENV node --test'
check deny $'set -eo pipefail\n  npm test'
check deny 'set -e; git diff --quiet; npm run build'
check allow 'set -e; set -u; head -n 2 result'
check allow 'git diff --quiet; git diff --quiet'
check allow 'if git diff --quiet; then printf clean; fi'
check allow 'set +x; printf ok'
check allow 'set -e -o pipefail; printf ok'
check allow 'set -e -u -o pipefail; git diff --quiet HEAD~1 HEAD'
check deny 'set -o xtrace; npm test'
check deny 'set -e -o pipefail; npm test'
check deny 'set +x; npm test'
check deny 'if git diff --quiet; then npm test; fi'
check deny 'if git diff --quiet; then printf safe; else npm run build; fi'
check deny 'git diff --quiet HEAD^ HEAD; npm test'
check deny 'env -u NODE_ENV npm --prefix app run build'
check allow 'env -u NODE_ENV npm --prefix app run build 2>&1 | tail -n 15'
large=$(mktemp --suffix='.json' '/tmp/guard large.XXXXXXXX')
trap 'unlink "$large"' EXIT
truncate -s 41000 "$large"
check allow "git diff --quiet -- \"$large\""
check allow "git diff --quiet -- '$large'"
check deny "git diff --quiet -- \"$large\"; npm test"
check allow 'git diff --quiet HEAD~1 HEAD'
check deny "git diff --quiet -- '$large'; cat '$large'"
check deny "cat \"$large\""
check allow "cat \"$large\" | head -n 4"
printf 'Output guard checks passed\n'
