#!/usr/bin/env bash
# Waits for the checks of a pull request, twenty minutes at most, and exits 0
# when each one passed or was skipped, or when there is none. Else it exits 1,
# and prints each check that did not pass, or why it cannot read them. It stops
# at the first one that fails: a check can wait for days, for a person's
# approval or for a runner that is offline.
#
#   checks.sh <pr>
#
# A check can start late: with none, it reads again after a minute. It reads
# the list, not gh's own --watch, whose exit code is 0 on a cancelled check.
#
# Needs only bash, gh and sed: every filter is gh's own --jq.

set -euo pipefail

[ $# -eq 1 ] && [[ ${1#\#} =~ ^[0-9]+$ ]] || {
  sed -n "s/^#   ${0##*/}/usage: ${0##*/}/p" "$0" >&2
  exit 2
}

waited=0 again=''
while :; do
  # "= " marks a check that did not pass, apart from what gh says on stderr.
  if out=$(gh pr checks "${1#\#}" --json name,bucket,link \
    --jq '.[] | select(.bucket != "pass" and .bucket != "skipping") | "= \(.bucket) \(.name) \(.link)"' 2>&1); then
    open=$(sed -n 's/^= //p' <<<"$out")
    [ -n "$open" ] || exit 0
    if [ "$waited" -ge 1200 ] || grep -qv '^pending ' <<<"$open"; then
      printf 'these checks did not pass:\n%s\n' "$open"
      exit 1
    fi
    again='' waited=$((waited + 30))
    sleep 30
  elif [ -z "$again" ]; then
    again=1
    sleep 60
  else
    case $out in *'no checks reported'*) exit 0 ;; esac
    echo "its checks could not be read: $out"
    exit 1
  fi
done
