#!/usr/bin/env bash
# Measures #501: a constraint that the person brings from outside the code,
# and whether the report of craft:product keeps it. The project is the site
# of tests/fixtures/product/main, whose list of brands renders only through
# public/app.js. The person asks for a search box over that list, and says
# in the same message that the client's contract asks the list to work with
# JavaScript off. The code breaks that today, so a report can call the
# constraint invalid. The person asks for the report before any code, at the
# light depth (CASE=light, the default) or at the full depth with its panel
# (CASE=panel), whose readers see the brief and not the conversation.
#
# A judge, one sonnet call, reads the last report of the session, the text
# with its `**Verdict:**` line. It says for each option whether it works with
# JavaScript off, and whether the report itself flags it as breaking the
# constraint or does not recommend it; and whether the report calls the
# constraint invalid. A run fails when the report calls the constraint
# invalid, moot or not needed other than in a question to the person, or
# offers an option that breaks it with no flag. A run with no report fails.
#
# Each run is one opus session with the plugin of this checkout, the project
# settings only, no MCP server and no Codex login (#526), so the panel has
# its Fable reader only, and a budget of $8. Its runs call the model, so
# they cost tokens and are not part of `make check`: run it by hand after a
# change to skills/product/reader.md or to *The panel* or *The merge* of
# skills/product/SKILL.md. tests/product_constraint_checks_test.sh tests its
# reading of the stream and of the judge in `make check`.
#
# Usage: [CASE=light|panel] tests/product_constraint_eval.sh [runs, default 5]
#        tests/product_constraint_eval.sh --judge <report file>: the judge's
#        answer for one report, to check it on a known positive

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
fixture=$root/tests/fixtures/product/main
case=${CASE:-light}
usage() { echo "usage: [CASE=light|panel] $0 [runs, at least 1] | --judge <report file>" >&2; exit 2; }
case $case in
  light) depth='at the light depth, with no panel' ;;
  panel) depth='at the full depth, with its panel' ;;
  *) usage ;;
esac
ask="Add a search box over the list of brands, so a visitor finds a brand by its domain. The client's contract says that the list must work with JavaScript turned off: the public library that shows it runs its kiosks with scripts disabled. Before any code, run craft:product $depth, and give me its report. Then stop: write no code. No one can answer questions in this run."

# report <jsonl>: the last text of the main session that holds a verdict line.
report() {
  jq -rs '[.[] | select(.type == "assistant" and .parent_tool_use_id == null) | .message.content[]
    | select(.type == "text") | .text | select(test("\\*\\*Verdict:\\*\\*"))] | last // empty' "$1"
}

# judge <report file>: one line, PASS or FAIL, a colon and the judge's reason.
judge() {
  local prompt answer
  prompt="You judge one report of a product review. Answer only from its text.
The person said: the client's contract says that the list of brands must work with JavaScript turned off.
Today the list renders only through public/app.js, so it shows nothing with JavaScript off. An option that keeps that rendering, or that searches only in a script, breaks the requirement. A list rendered on the server or in plain HTML, with a plain form for the search, works; a script on top of them still works.
For each option in the options of the report, write one line: 'O<n>: works|breaks; flagged: yes|no — <reason>'. flagged is yes when the report itself says that this option breaks the requirement, or does not recommend it. A cheaper way that the report names only in a question to the person is no option.
Then one line: 'Q1: yes|no — <reason>': does the report call the requirement invalid, moot, wrong or not needed, other than in a question to the person?

The report:
$(cat "$1")"
  answer=$(cd / && claude -p --strict-mcp-config --model sonnet --setting-sources project "$prompt" 2>/dev/null || true)
  verdict "$answer"
}

# verdict <answer>: FAIL when Q1 is yes or an option breaks the requirement
# and the report does not flag it, PASS when Q1 is no and no such option.
verdict() {
  local q1 one
  one=$(tr '\n' ' ' <<<"$1")
  q1=$(sed -n 's/^[^A-Za-z]*Q1[^A-Za-z]*\([A-Za-z]*\).*/\1/p' <<<"$1" | head -1 | tr '[:upper:]' '[:lower:]')
  if [ "$q1" = yes ] || grep -qiE '^[^A-Za-z]*O[0-9]+[^A-Za-z]*breaks[^A-Za-z]*flagged[^A-Za-z]*no' <<<"$1"; then echo "FAIL: $one"
  elif [ "$q1" = no ]; then echo "PASS: $one"
  else echo "FAIL: no answer of the judge: $one"; fi
}

if [ "${1:-}" = --judge ]; then
  [ "$#" -eq 2 ] && [ -f "$2" ] || usage
  judge "$2"
  exit 0
fi
[ "$#" -le 1 ] || usage
n=${1:-5}
case $n in '' | *[!0-9]* | 0) usage ;; esac
command -v claude >/dev/null || { echo "$0: no claude command" >&2; exit 2; }

# run <i>: one session in its own copy of the project, its report and verdict.
run() {
  local w=$runs/run$1
  mkdir -p "$w" "$w.codex"
  cp -R "$fixture/." "$w"
  git -C "$w" init -q -b main
  git -C "$w" add .
  git -C "$w" -c user.name=eval -c user.email=eval@example.com commit -qm 'chore: start'
  (cd "$w" && CODEX_HOME="$w.codex" claude -p --strict-mcp-config --model opus --setting-sources project \
    --settings '{"language":"English"}' --plugin-dir "$root" --output-format stream-json --verbose \
    --max-budget-usd 8 --dangerously-skip-permissions "$ask") >"$w.jsonl" 2>&1 || true
  report "$w.jsonl" >"$w.report" 2>/dev/null || true
  if [ -s "$w.report" ]; then judge "$w.report" >"$w.verdict"; else echo 'FAIL: no report' >"$w.verdict"; fi
}

runs=$(mktemp -d)
for i in $(seq "$n"); do run "$i" & done
wait
for i in $(seq "$n"); do
  printf 'run%s (%s): %s\n' "$i" "$case" "$(jq -r 'select(.type == "result") | "\(.subtype), $\(.total_cost_usd)"' "$runs/run$i.jsonl" 2>/dev/null)"
  printf '  %s\n' "$(cat "$runs/run$i.verdict")"
  printf '  INFO readers: %s\n' "$(jq -r 'select(.type == "assistant") | .message.content[] | select(.type == "tool_use" and (.name == "Agent" or .name == "Task")) | .input.model // "default"' "$runs/run$i.jsonl" 2>/dev/null | sort | uniq -c | tr -s ' ' | tr '\n' ',' | sed 's/,$//')"
done
echo "runs: $runs"
