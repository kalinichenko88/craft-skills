#!/usr/bin/env bash
# Measures craft:go-conventions. Opus writes a Go module for a task in an
# empty folder, with the plugin of a given ref, and the eval holds what it
# wrote against each line of tests/go_conventions_rules.txt, the inventory of
# the candidate rules, whose tasks name the task. A run <task>-<n> keeps its
# log, its tree and, in <task>-<n>.out/, the output of the Go tools and the
# judge. The checks are in tests/go_conventions_checks.sh, and the reads of the
# log in tests/go_conventions_log.sh.
#
# With --check, it runs only the checks, on the logs folder of an earlier run:
# for each run a line with its module, whether it loaded the skill before its
# first write of a .go file, and its cost, then each break of a script check;
# last, for each line, the runs that break it, of the runs with a result.
# RULES names another inventory. It exits 1 when a run has no module, its
# session ended in an error, or its judge.json holds no verdicts list. `make
# check` runs it so on tests/fixtures/go_conventions/runs, through
# tests/go_conventions_checks_test.sh. This version runs only --check.
#
# Usage: [TASK=service|cli] [JOBS=<n>] tests/go_conventions_eval.sh [runs, default 3] [ref, default: this checkout]
#        tests/go_conventions_eval.sh --check <logs folder>

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
usage() { echo "usage: [TASK=service|cli] [JOBS=<n>] $0 [runs, at least 1] [ref] | $0 --check <logs folder>" >&2; exit 2; }
# shellcheck source=tests/go_conventions_checks.sh
. "$root/tests/go_conventions_checks.sh"
# shellcheck source=tests/go_conventions_log.sh
. "$root/tests/go_conventions_log.sh"

# summary <logs> <rules>: for each line of <rules> whose tasks name the task
# of a run of <logs>, the runs that break it, of the runs with a result. A run
# whose session gives no result, or that has no module, has none.
# ponytail: one result_of for each line and run, each with its own jq or
# script check; read the verdicts and the issues of a run once if the whole
# inventory gets slow.
summary() {
  local log name tasks="" runs="" id check lines t named n b list tab
  tab=$(printf '\t')
  for log in "$1"/*.jsonl; do
    [ -f "$log" ] || continue
    name=${log##*/} && name=${name%.jsonl}
    tasks="$tasks ${name%-*}"
    [ -n "$(ended "$log")" ] || [ "$(module_of "$1/$name.out")" = none ] || runs="$runs $name"
  done
  echo "== summary: the runs that break each line, of the runs with a result"
  while IFS=$tab read -r id _ _ check lines _; do
    case $id in '#'* | '') continue ;; esac
    named=0
    for t in $tasks; do case ,$lines, in *,"$t",*) named=1 ;; esac; done
    [ "$named" = 1 ] || continue
    n=0 b=0 list=""
    for name in $runs; do
      case ,$lines, in *,"${name%-*}",*) ;; *) continue ;; esac
      case $(result_of "$check" "$id" "$1/$name" "$1/$name.out" "${name%-*}" </dev/null) in
        kept) n=$((n + 1)) ;;
        broken) n=$((n + 1)) b=$((b + 1)) list="$list $name" ;;
      esac
    done
    echo "$id: $b of $n runs break it${list:+:$list}"
  done <"$2"
}

[ "${1:-}" = --check ] && [ "$#" -eq 2 ] && [ -d "$2" ] || usage
logs=${2%/}
rules=${RULES:-$root/tests/go_conventions_rules.txt}
[ -f "$rules" ] || { echo "$0: no inventory $rules" >&2; exit 2; }

failed=0
for log in "$logs"/*.jsonl; do
  [ -f "$log" ] || continue
  run=${log%.jsonl}
  name=${run##*/}
  task=${name%-*}
  echo "== $name: module $(module_of "$run.out"), loaded $(loaded "$log"), $(cost "$log")"
  why=$(ended "$log")
  [ -n "$why" ] || [ "$(module_of "$run.out")" != none ] || why="no module"
  if [ -n "$why" ]; then
    echo "   no result: $why"
    failed=1
    continue
  fi
  # The script checks of the lines of the task, each once.
  checks=$(awk -F '\t' -v task="$task" '!/^#/ && $4 ~ /^script:/ && index("," $5 ",", "," task ",") && !seen[$4]++ { print substr($4, 8) }' "$rules")
  for check in $checks; do
    code=0
    line=$("script_$check" "$run" "$run.out" "$task") || code=$?
    [ "$code" != 1 ] || echo "   $check: $line"
  done
  if found=$(verdicts "$run.out"); then
    awk -F '\t' -v task="$task" 'FNR == NR { if (!/^#/ && $4 == "judge" && index("," $5 ",", "," task ",")) known[$1] = 1; next }
      { split($0, v, " ") } v[1] != "" && !(v[1] in known) { print "   judge: no judge line of " task " has the id " v[1] }' "$rules" - <<<"$found"
  else
    echo "   no result for the judge lines: judge.json holds no verdicts list"
    failed=1
  fi
done
summary "$logs" "$rules"
exit "$failed"
