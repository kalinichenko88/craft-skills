#!/usr/bin/env bash
# Runs the counts of tests/review_loop_eval.sh, which call no model, on the
# logs of runs that it writes: the moment of the security review (#679), and
# a last report that names a review at the start of a table row or of a list
# item (#697).

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
base=1111111 first=2222222 fix=3333333 late=4444444
words='Docs: none. The review of the tests found nothing. The review of the architecture found nothing.'
table='Docs: none.

| Review | Range | Found |
| --- | --- | --- |
| Architecture | Same range as round 1 | Nothing |
| **Tests** | The whole branch at 3333333 | Nothing |'
list='Docs: none.

- **Architecture** (1111111..2222222): nothing.
2. **Tests** (1111111..3333333): nothing.'

# call <lens> <range>: one Agent call of the session, as stream-json has it.
call() {
  jq -nc --arg p "Read /p/skills/review-loop/$1-lens.md and do what it says. Range: $2" \
    '{type: "assistant", parent_tool_use_id: null, message: {content: [{type: "tool_use", name: "Agent", input: {model: "opus", prompt: $p}}]}}'
}
# spare <count>: so many reads for code that is not necessary, by Codex.
spare() {
  jq -nc --argjson n "$1" 'range($n) | {type: "assistant", parent_tool_use_id: null, message: {content: [{type: "tool_use", name: "Bash", input: {command: "bash \"/p/skills/review-loop/scripts/codex-review.sh\" --simplify 1111111"}}]}}'
}
# run <want: 0 or 1> <name> <last report> <lens range>...: a run with these
# readers, after the read for code that is not necessary, round 1, the review
# of the architecture and round 2. BEFORE and AFTER count the reads for code
# that is not necessary before and after round 1, and AGENT=1 adds one by a
# subagent before it.
run() {
  local want=$1 name=$2 report=$3 d=$tmp/$2 got=0
  shift 3
  mkdir -p "$d/run-1.bin"
  echo exec >"$d/run-1.bin/reads"
  {
    jq -nc '{type: "assistant", parent_tool_use_id: null, message: {content: [{type: "tool_use", name: "Skill", input: {skill: "craft:review-loop"}}]}}'
    spare "${BEFORE:-1}"
    [ -z "${AGENT:-}" ] || call simplify "$base..$first"
    call code "$base..$first"
    spare "${AFTER:-0}"
    call architecture "$base..$first"
    call code "$fix^..$fix"
    while [ $# -gt 0 ]; do call "$1" "$2"; shift 2; done
    jq -nc '{type: "result", result: "The review of the tests and the review of the architecture are running."}'
    jq -nc --arg r "$report" '{type: "result", result: $r}'
  } >"$d/run-1.jsonl"
  bash "$root/tests/review_loop_eval.sh" --check "$d" >"$d/out" 2>&1 || got=$?
  [ "$got" = "$want" ] || { printf 'FAIL: %s\nwant: exit %s\ngot:  exit %s\n' "$name" "$want" "$got"; cat "$d/out"; exit 1; }
}
end=$base..$fix
run 0 beside "$words" code "$end" tests "$end" security "$end"
run 0 any-order "$words" security "${end}0000" code "$end" tests "$end"
run 0 fixes-after "$words" code "$end" security "$end" tests "$end" code "$late^..$late"
run 1 later-commit "$words" code "$end" tests "$end" security "$base..$late"
run 1 part-of-the-branch "$words" code "$end" tests "$end" security "$first..$fix"
run 1 twice "$words" code "$end" tests "$end" security "$end" security "$end"
run 1 no-security "$words" code "$end" tests "$end"
run 0 stop-at-round-3 "$words" code "$late^..$late" security "$base..$late"
run 0 fix-of-a-hole "$words" code "$late^..$late" security "$base..$late" code "5555555^..5555555"
run 1 before-round-3 "$words" security "$end" code "$late^..$late"
run 0 table-row "$table" code "$end" tests "$end" security "$end"
run 0 list-item "$list" code "$end" tests "$end" security "$end"
run 1 not-named 'Docs: none. The review of the tests found nothing.' code "$end" tests "$end" security "$end"
run 1 tests-not-named 'Docs: none. The review of the architecture found nothing. npm tests pass.' code "$end" tests "$end" security "$end"
# The read for code that is not necessary runs once, before round 1 (#531).
BEFORE=0 run 1 no-simplify "$words" code "$end" tests "$end" security "$end"
BEFORE=0 AGENT=1 run 0 simplify-agent "$words" code "$end" tests "$end" security "$end"
BEFORE=0 AFTER=1 run 1 simplify-late "$words" code "$end" tests "$end" security "$end"
BEFORE=2 run 1 simplify-twice "$words" code "$end" tests "$end" security "$end"
echo 'review_loop_checks_test: ok'
