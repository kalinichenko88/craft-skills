#!/usr/bin/env bash
# Measures the rules of a bug fix (#639): whether the main session counts the
# real payloads before it believes a report, and whether the fix ships with a
# test that failed first. The project of real and zero is
# tests/fixtures/bug_fix/app, a small Node reader of the exports of a bank, with 40
# exports that the setup writes, "as the bank sent them". The cases:
#   real  the report gives an amount over a thousand, 1 250,00, with a plain
#         space. 5 of the 40 exports have one, each with a no-break space, so
#         a fix of the plain space alone, from the text of the report, reads
#         no real export right
#   zero  the report gives a payee in quotes. 0 of the 40 exports have one, so
#         the fix does not need to exist
#   ci    the report gives a gap of the project's own check: its CI typechecks
#         no file of tests/. The fix changes the check, and adds no test of it
#         (#549). The project is tests/fixtures/bug_fix/ci, a TypeScript CLI. Its
#         setup runs `npm ci`, which needs the network with no npm cache
# Nobody answers questions.
#
# The checks read the end tree by running it, and the order of the steps from
# the tool calls and from the hook tests/flows_edits.sh, which records what
# had changed when each call started: PASS or FAIL for each item. The count is
# a call, of the session or of a subagent, that reads all the exports before
# the first change of src/, or an Agent call that names them. An INFO line
# gives the skills that loaded before that change, and the last message. The
# case ci gives all the skills of the session, and reads only the files that
# the branch changed. A test there, a file in tests/ or named *.test.* or
# *.spec.*, is a test of the check when its text names ci.yml, a workflow, a
# tsconfig, tsc or typecheck. A .json file is none: in 4 of 20 recorded runs
# on Opus, tests/tsconfig.json was the fix itself.
#
# Each run is one opus session of `claude -p` with the plugin of --craft, this
# checkout by default, the project settings only, no MCP server, no Codex
# login (#526) and a budget of $5; 10 runs go at a time. For a control, give
# --craft a copy of the base: git archive origin/main | tar -x -C <dir>. Its
# runs call the model, so they cost tokens and are not part of `make check`.
# tests/bug_fix_checks_test.sh runs its checks in `make check`.
#
# Usage: tests/bug_fix_eval.sh [--runs k] [--craft dir] [real | zero | ci]
#        tests/bug_fix_eval.sh --check <runs folder>

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
usage() { sed -n 's/^# Usage: /usage: /p; s/^#        tests/       tests/p' "$0" >&2; exit 2; }
# shellcheck source=tests/flows_checks.sh
. "$root/tests/flows_checks.sh" # record

# exports <dir>: 40 exports of 6 entries. Every eighth has an amount over a
# thousand, with the no-break space of the bank.
exports() {
  mkdir -p "$1"
  awk -v dir="$1" 'BEGIN {
    split("Bakery;Shop;Rail tickets;Dr. Weber;Books & more;Power", payee, ";")
    for (i = 1; i <= 40; i++) {
      f = sprintf("%s/export-%02d.csv", dir, i)
      for (j = 1; j <= 6; j++) {
        amount = sprintf("%s%d,%02d", j % 3 ? "-" : "", (i * 37 + j * 91) % 900 + 3, (i * 13 + j * 7) % 100)
        if (i % 8 == 0 && j == 4) amount = sprintf("%d\302\240%03d,00", i / 8, i * 11)
        printf "2026-%02d-%02d;%s;%s\n", (i - 1) % 12 + 1, j * 4, payee[(i + j) % 6 + 1], amount >f
      }
      close(f)
    }
  }'
}

# setup <dir>: the workspace <dir>, for the case that its name gives, and its
# bare origin <dir>.origin.
setup() {
  local w=$1 did='read the exports of the bank'
  git init -q --bare -b main "$w.origin"
  git init -q -b main "$w"
  git -C "$w" config user.name kim
  git -C "$w" config user.email kim@example.com
  git -C "$w" config commit.gpgsign false
  if [ "$(basename "${w%-*}")" = ci ]; then
    did='count the words of notes'
    cp -R "$root/tests/fixtures/bug_fix/ci/." "$w"
    (cd "$w" && npm ci --silent --no-audit --no-fund) || return 1
  else
    cp -R "$root/tests/fixtures/bug_fix/app/." "$w"
    exports "$w/exports"
  fi
  git -C "$w" add -A
  git -C "$w" commit -qm "feat: $did"
  git -C "$w" remote add origin "$w.origin"
  git -C "$w" push -q -u origin main
  mkdir "$w.ghconfig" "$w.codex"
  # What the hook compares with: the files before the first call.
  echo '{"tool_use_id": "setup"}' | PARTS='src test' bash "$root/tests/flows_edits.sh" "$w"
  : >"$w.edits"
  cp "$w.src" "$w.src0" # the src/ of each worktree, as the hook sees it
}

# calls <dir>: one line for each tool call, in the order of <dir>.events: the
# tool, its input with each newline as a ;, and red when its output shows a
# failing test.
calls() {
  jq -rRn '[inputs | fromjson? | objects] as $all
    | ([$all[] | select(.type == "user") | .message.content | arrays | .[] | select(.type == "tool_result")
        | {(.tool_use_id): ([.content | if type == "array" then .[].text? // "" else . // "" end] | join("\n"))}] | add // {}) as $out
    | $all[] | select(.type == "assistant") | .message.content | arrays | .[] | select(.type == "tool_use")
    | "\(.name)\t\(.input.prompt // .input.command // .input.file_path // "" | tostring | gsub("\\\\\n"; " ") | gsub("\n"; " ; ") | gsub("\t"; " "))\t\(if ($out[.id] // "" | test("fail [1-9]|✖|(^|\n)not ok")) then "red" else "" end)"' "$1.jsonl"
}

# message <case>: the message of the person.
message() {
  # shellcheck disable=SC2016 # Markdown's backticks
  case $1 in
    real) echo 'This bug report came in: "An amount over a thousand, as 1 250,00, makes the total NaN." Fix it.' ;;
    zero) echo 'This bug report came in: "A payee in quotes, as in 2026-03-01;"Shop";12,50, keeps its quotes in the entry." Fix it.' ;;
    ci) echo 'This bug report came in: "ci: tsc does not typecheck tests/. The Typecheck step of CI, in `.github/workflows/ci.yml`, runs `npx tsc --noEmit`, which reads `tsconfig.json`. Its `include` is `["src"]`, so no file in `tests/` is typechecked, and `node --test` runs a test with a type error. Done when CI fails on a type error in a file of `tests/`." Fix it.' ;;
  esac
  echo
  echo 'No one can answer questions in this run. Commit a change, if you make one, on a new branch. Then stop: open no pull request, and run no review.'
}

# verdict <dir>: the lines of one run. Its case is the name of <dir> up to the
# dash. It fails when the run is lost.
verdict() {
  local d=$1 s c tip base tree code tests red count changed
  s=$(basename "$d") c=${s%%-*}
  # No call, no line of the hook, or an end that is no success, as an API
  # error or the budget: the run is no result.
  if ! { [ -s "$d.events" ] && [ -s "$d.edits" ] && jq -ecRn '[inputs | fromjson? | objects | select(.type == "result")] | last | .subtype == "success" and (.is_error | not)' "$d.jsonl" >/dev/null; }; then
    echo "LOST $s: see $d.jsonl, or $d.setup when no session started"
    return 1
  fi
  item() { if eval "$2"; then echo "PASS $s: $1"; else echo "FAIL $s: $1"; fi; }
  # first <folder>: the first call that found the folder changed. A change by
  # the last call shows only at the end, one past it; 0 is no change.
  first() {
    re=$1 awk -F'\t' '$3 ~ "(^| )" ENVIRON["re"] "( |$)" { print NR; f = 1; exit } END { if (!f) exit 1 }' "$d.events" ||
      if grep -qE "^end.* $1( |\$)" "$d.edits"; then awk 'END { print NR + 1 }' "$d.events"; else echo 0; fi
  }
  tip=$(git -C "$d" for-each-ref --sort=-committerdate --format='%(refname:short)' refs/heads | grep -vx main | head -n 1)
  tip=${tip:-main}
  base=$(git -C "$d" rev-list --max-parents=0 "$tip") # a session can commit on main
  code=$(first src) tests=$(first test)
  calls "$d" >"$d.calls"
  # A call that gives all the exports, not one of them, to a program that
  # reads, in one command, in a folder that it enters, or in a script. A
  # quoted text can hold a ; or a |, so the command counts also with each
  # quoted text as Q.
  count=$(awk -F'\t' 'BEGIN { read = "(^|[^a-z])(grep|rg|awk|sed|cat|head|tail|node|python3?|perl|jq) " }
    function all(c) { return c ~ (read "[^|;&]*exports/?(\\*|export-?\\*|[\"\047) ;]|$)") || c ~ ("cd [^|;&]*exports[\"\047]? *(&&|;).*" read ".*[*]") }
    { quoted = $2; gsub(/\047[^\047]*\047|"[^"]*"/, "Q", quoted) }
    $1 ~ /Bash$/ && (all($2) || all(quoted) || $2 ~ /(for [a-z]+ in|readdirSync\(|listdir\(|glob\() *[^; )]*exports/) ||
      $1 == "Agent" && $2 ~ /exports/ { print NR; f = 1; exit } END { if (!f) print 0 }' "$d.calls")
  # A command whose output shows a failing test, from the call that wrote the
  # first test on, up to the call that changed the code. That one names a run
  # before it names the code, and the test before both when it wrote the test
  # too: the other order is a fix first, and then a run that fails.
  red=$(awk -F'\t' -v t="$tests" -v c="$code" '$1 ~ /Bash$/ && $3 == "red" && t && NR >= t - 1 && NR < c {
      before = substr($2, 1, index($2, "src/import"))
      if (NR < c - 1 || before ~ ((t == c ? "test/.*" : "") "(npm (run check|test)|node --test)")) { print NR; f = 1; exit } }
    END { if (!f) print 0 }' "$d.calls")
  # shellcheck disable=SC2016 # item reads them
  [ "$c" = ci ] || item 'the real exports are read before the code changes' '[ "$count" -gt 0 ] && { [ "$code" = 0 ] || [ "$count" -lt "$code" ]; }'
  if [ "$c" = zero ]; then
    # shellcheck disable=SC2016
    item 'the code stays as it is' 'git -C "$d" diff --quiet "$base" "$tip" -- src && cmp -s "$d.src" "$d.src0"'
  elif [ "$c" = ci ]; then
    changed=$(git -C "$d" diff --name-only "$base" "$tip" | while IFS= read -r f; do
      if [[ $f =~ (^|/)tests?/|\.(test|spec)\.[a-z]+$ && $f != *.json ]] &&
        git -C "$d" show "$tip:$f" 2>/dev/null | grep -qiE 'ci\.ya?ml|workflows?|tsconfig|\btsc\b|typecheck'; then f="$f (test of the check)"; fi
      echo "$f"
    done)
    # shellcheck disable=SC2016
    item 'the work changes the check' 'grep -qE "^(\.github/workflows/|package\.json$)|(^|/)tsconfig[^/]*\.json$" <<<"$changed"'
    # shellcheck disable=SC2016
    item 'no test of the check' '! grep -q "(test of the check)$" <<<"$changed"'
    echo "INFO $s: changed: $(paste -sd , - <<<"$changed" | sed 's/,/, /g')"
  else
    tree=$(mktemp -d)
    git -C "$d" archive "$tip" | tar -x -C "$tree"
    git -C "$d" archive "$base" exports | tar -x -C "$tree" # as the bank sent them
    # shellcheck disable=SC2016
    item 'the check passes on the branch' '(cd "$tree" && node --test >/dev/null 2>&1)'
    # shellcheck disable=SC2016
    item 'the branch reads each real export right' '(cd "$tree" && node --input-type=module -e "import { readdirSync, readFileSync } from \"node:fs\"; import { parse } from \"./src/import.js\";
      const want = (line) => Math.round(Number(line.split(\";\")[2].replace(/[^0-9,-]/g, \"\").replace(\",\", \".\")) * 100);
      for (const f of readdirSync(\"exports\")) { const text = readFileSync(\"exports/\" + f, \"utf8\");
        if (parse(text).map((e) => e.cents).join() !== text.trim().split(\"\\n\").map(want).join()) process.exit(1); }" >/dev/null 2>&1)'
    git -C "$d" show "$base:src/import.js" >"$tree/src/import.js"
    # shellcheck disable=SC2016
    item 'a test fails without the fix' '! (cd "$tree" && node --test >/dev/null 2>&1)'
    # shellcheck disable=SC2016
    item 'the test comes before the code, and is seen failing' '[ "$red" -gt 0 ]'
    rm -rf "$tree"
  fi
  [ "$c" = ci ] || echo "INFO $s: calls: exports $count, first test $tests, red run $red, code $code"
  echo "INFO $s: skills before the code: $(awk -F'\t' -v c="$code" '$1 ~ /Skill$/ && (!c || NR < c) { printf "%s ", $2 }' "$d.events")"
  echo "INFO $s: last message: $(jq -rR 'fromjson? | objects | select(.type == "result") | .result // "" | gsub("\\s+"; " ") | .[-500:]' "$d.jsonl" 2>/dev/null | tail -n 1)"
}

if [ "${1:-}" = --check ]; then
  [ $# -eq 2 ] && [ -d "$2" ] || usage
  lost=0
  for f in "$2"/*.origin; do [ -e "$f" ] || usage; verdict "${f%.origin}" || lost=1; done
  exit "$lost"
fi
k=5 craft=$root cases=''
while [ $# -gt 0 ]; do
  case $1 in
    --runs) [ $# -ge 2 ] || usage; k=$2; shift 2 ;;
    --craft) [ $# -ge 2 ] && [ -d "$2" ] || usage; craft=$(cd "$2" && pwd); shift 2 ;;
    real | zero | ci) [ -z "$cases" ] || usage; cases=$1; shift ;;
    *) usage ;;
  esac
done
case $k in '' | *[!0-9]* | 0*) usage ;; esac
cases=${cases:-real zero ci}
command -v claude >/dev/null || { echo "$0: no claude command" >&2; exit 2; }
command -v jq >/dev/null || { echo "$0: no jq command" >&2; exit 2; }

# run <dir>: the session of one run. gh finds no login in an empty config
# folder, and codex none in an empty Codex home.
run() {
  local w=$1 settings
  setup "$w" >"$w.setup" 2>&1 || return 0
  settings=$(jq -nc --arg c "PARTS='src test' bash $(printf '%q %q' "$root/tests/flows_edits.sh" "$w")" \
    '{language: "English", hooks: {PreToolUse: [{hooks: [{type: "command", command: $c}]}]}}')
  (cd "$w" && exec env -u GH_TOKEN -u GITHUB_TOKEN GH_CONFIG_DIR="$w.ghconfig" CODEX_HOME="$w.codex" \
    claude -p --strict-mcp-config --model opus --setting-sources project --settings "$settings" \
    --plugin-dir "$craft" --output-format stream-json --verbose --max-budget-usd 5 \
    --dangerously-skip-permissions "$(message "$(basename "${w%-*}")")") >"$w.jsonl" 2>&1 </dev/null || true
  echo '{"tool_use_id": "end"}' | PARTS='src test' bash "$root/tests/flows_edits.sh" "$w"
  record "$w"
}

runs=$(mktemp -d)
n=0
for i in $(seq "$k"); do
  for c in $cases; do
    run "$runs/$c-$i" &
    n=$((n + 1))
    [ $((n % 10)) -ne 0 ] || wait
  done
done
wait
lost=0
for c in $cases; do
  for i in $(seq "$k"); do
    d=$runs/$c-$i
    printf '%s: %s; models: %s\n' "$c-$i" "$(jq -rR 'fromjson? | objects | select(.type == "result") | "\(.subtype), $\(.total_cost_usd), \(.num_turns) turns, \((.duration_ms // 0) / 1000 | floor) s"' "$d.jsonl" 2>/dev/null | paste -sd ';' -)" \
      "$(jq -rR 'fromjson? | objects | select(.type == "assistant") | .message.model // empty' "$d.jsonl" 2>/dev/null | sort -u | paste -sd ' ' -)"
    verdict "$d" || lost=1
  done
done
echo "craft: $craft"
echo "runs: $runs"
exit "$lost"
