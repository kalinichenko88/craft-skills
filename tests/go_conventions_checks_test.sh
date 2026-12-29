#!/usr/bin/env bash
# Checks tests/go_conventions_rules.txt, the inventory of the candidate rules
# of the Go conventions document. Each line that is not a comment has 7 fields
# split by a tab: a unique id; a kind, choice, practice or open; a file of the
# skill; a check, judge, script:<name>, or lint:<name> or lint:<name>:<regex>
# with a linter or a formatter that skills/go-conventions/golangci.yml enables
# and a regex that jq can compile; its tasks or none; its result; and its rule.
# A line whose result is out <reason> has the tasks none, and its lint:<name>
# can name a linter that the config no longer enables. A judge line whose
# result is kept has the tasks none too, so the judge does not read it.
# First checks the shape check on shape-rules.txt, with one fault in each bad
# line, then the inventory, then the samples of the judge in
# tests/fixtures/go_conventions: each id of a .ids file is a judge line of its
# task, a sample holds no copy of a file of reference/, and the .golangci.yml
# of reference/ and of each built sample is the config of the skill.
#
# Then it runs the checks of tests/go_conventions_eval.sh, with no Go, on the
# cases of tests/fixtures/go_conventions/runs, and compares the output with
# its expected.txt. Its rules.txt holds the lines of the inventory for each
# script check, one lint line and one judge line. service-1 and cli-1 are the
# pilot runs of the eval, one session of each task on the base, trimmed as
# service-2 below. The ask of service-1 did not yet end with "Do not ask
# questions", and the lint of both ran again with the config in their
# .out/golangci.yml. Their logs keep only the tool calls and the result lines,
# with the fields that the checks read; judge.json, the verdicts of the judge
# line; judge-call.json, only is_error, duration_ms, result, total_cost_usd
# and usage; and /work stands for the logs folder, /tmp for the temp folder of
# the machine. service-2 is a copy of reference/ as it was when the cases were
# built, with no go.sum, and with the output of the Go tools of a run on it,
# trimmed: list.json with no Deps, Target, Stale and StaleReason, and
# test.json with no output events. Its log and its judge.json are written by
# hand, and keep each line. The other built cases are changed copies of it,
# each change in the tree and in the output of the tools on the changed tree:
#   service-3  breaks each line that a service can break; go build passes and
#              go vet fails; the Skill call comes after the first Write of a
#              .go file; judge.json holds a line of text before its JSON, a
#              closing fence after it, and an id that no line has
#   service-4  a type error: go build fails, and lint.json holds only typecheck
#   service-5  no go.mod, so its module is none
#   cli-2      breaks no-logger, run-main and exit-in-main; its judge.json holds
#              no verdicts list
#   cli-3      a session that ended in an error, with a part of a tree
# Then module_root on two trees, a judge line with no verdict, a list.json
# that jq cannot read, a Bash write of main.go before the Skill call, and for
# each script:<name> of the inventory, its check and its no result on a run
# with no module.
#
# Last, the live arm, with the stub claude, go and golangci-lint of
# tests/go_conventions_harness.sh first on PATH, so no model and no Go runs: a
# wrong call or a missing tool exits 2 with no call of the model, a judge reply
# that fails the check on the samples stops the eval before its sessions, and
# the judge's prompt on the reference holds a judge line and a file with its
# lines numbered, in a call with no tool and no session kept. Then the whole
# arm, on a copy of the eval and its samples: the sessions, their isolation
# flags and their waves, the tools and the judge of each run and their
# TMPDIRs, the --fix=false of each lint, and the Logs: line at the end. A
# session of service starts in an empty folder, and one of client in a copy
# of reference/.

set -eu

# shellcheck source=tests/go_conventions_harness.sh
. "$(dirname "$0")/go_conventions_harness.sh"

# shape <rules>: prints each fault of the inventory <rules> as
# "<line>: <fault>", and exits 1 when there is one. The names of the linters
# and the formatters come from enabled() of tests/go_conventions_checks.sh,
# and BAD holds each check lint:<name>:<regex> whose regex jq cannot compile.
shape() {
  BAD=$(jq -Rr 'split("\t")[3] // empty | . as $check | capture("^lint:[^:]*:(?<re>.*)").re as $re
    | select(try ("" | test($re) | false) catch true) | $check' "$1") awk -F '\t' '
    BEGIN { n = split(ENVIRON["BAD"], check, "\n"); for (i = 1; i <= n; i++) badre[check[i]] = 1 }
    function fault(text) { print FNR ": " text; bad = 1 }
    function tasks(list,   n, i, part, seen) {
      n = split(list, part, ",")
      if (n == 0) { fault("the tasks are empty"); return }
      for (i = 1; i <= n; i++) {
        if (part[i] !~ /^(service|client|cli|library|release)$/) {
          fault("the tasks " list " are not a list of service, client, cli, library and release")
          return
        }
        if (part[i] in seen) { fault("the tasks " list " name " part[i] " twice"); return }
        seen[part[i]] = 1
      }
    }
    FNR == NR { enabled[$0] = 1; next }
    /^#/ { next }
    NF != 7 { fault("has " NF " fields, not 7"); next }
    {
      if ($1 !~ /^[a-z0-9]+(-[a-z0-9]+)*$/) fault("the id " $1 " is not lowercase words joined by hyphens")
      else if ($1 in line) fault("the id " $1 " is the id of line " line[$1] " too")
      else line[$1] = FNR
      if ($2 !~ /^(choice|practice|open)$/) fault("the kind " $2 " is not choice, practice or open")
      if ($3 !~ /^(SKILL|structure|program|tests|http|storage|concurrency|library|release)\.md$/)
        fault("the file " $3 " is not a file of the skill")
      out = ($6 ~ /^out /)
      if (out && $5 != "none") fault("an out line has the tasks " $5 ", not none")
      if ($4 == "judge" && $6 ~ /^kept / && $5 != "none") fault("a kept line of the judge has the tasks " $5 ", not none")
      if ($4 ~ /^lint:/) {
        name = substr($4, 6)
        sub(/:.*/, "", name)
        if (!out && !(name in enabled)) fault("the check " $4 " names no linter or formatter that golangci.yml enables")
        if ($4 in badre) fault("the check " $4 " has a regex that jq cannot compile")
      } else if ($4 != "judge" && $4 !~ /^script:[a-z0-9]+(-[a-z0-9]+)*$/)
        fault("the check " $4 " is not judge, script:<name> or lint:<name>")
      if ($5 != "none") tasks($5)
      if ($6 != "" && $6 != "text" && $6 != "lint" &&
          $6 !~ /^kept ([0-9]|10)\/10 (service|client|cli|library|release) [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/ &&
          $6 !~ /^asked [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/ && $6 !~ /^out [^ ]/)
        fault("the result " $6 " is not empty, text, lint, kept <n>/10 <task> <date>, asked <date> or out <reason>")
      if ($7 == "") fault("the rule is empty")
    }
    END { exit bad }
  ' <(enabled) "$1"
}

# The known positive, shape-rules.txt: lines 1 to 8 are right, and each later
# line has the one fault that shape-faults.txt gives. A linter and a formatter
# of golangci.yml are both right checks, a linter with a regex too, and an out
# line can name a linter that the config no longer enables.
want=$(cat "$fixtures/shape-faults.txt")
code=0
got=$(shape "$fixtures/shape-rules.txt") || code=$?
[ "$code" = 1 ] && [ "$got" = "$want" ] || fail "the shape check exited $code, and does not give one fault for each bad line" "want: $want
got:  $got"

rules=$root/tests/go_conventions_rules.txt
[ -f "$rules" ] || fail 'tests/go_conventions_rules.txt does not exist' 'It holds the candidate rules of the conventions document, one rule a line.'
faults=$(shape "$rules") || fail 'tests/go_conventions_rules.txt has lines of a wrong shape' "$faults"

# An id of a .ids file that is no judge line of the task costs two judge calls
# before the eval fails on it.
for task in service cli client library release; do
  ids=$fixtures/judge/$task-negative.ids
  [ -s "$ids" ] || fail "judge/$task-negative.ids is missing or empty" 'It names the judge lines that the negative sample breaks.'
  bad=$(awk -F '\t' -v task="$task" 'FNR == NR { if (!/^#/ && $4 == "judge" && index("," $5 ",", "," task ",")) ok[$1] = 1; next }
    !($0 in ok) { print FNR ": " $0 }' "$rules" "$ids")
  [ -z "$bad" ] || fail "judge/$task-negative.ids names a line that is no judge line of $task" "$bad"
done

# reference/ is the start of a session, so it holds its config of
# golangci-lint. A sample in judge/ holds no file that build takes from
# reference/ or from the skill, and its built tree has the config of the
# skill, with the module path of the sample in the place of example.com/module.
config() {
  local module want
  module=$(sed -n 's/^module //p' "$1/go.mod" 2>/dev/null || true)
  want=$(sed "s#example.com/module#$module#" "$root/skills/go-conventions/golangci.yml")
  [ -n "$module" ] && [ "$(cat "$1/.golangci.yml" 2>/dev/null || true)" = "$want" ] ||
    fail "$2/.golangci.yml is not skills/go-conventions/golangci.yml with the module path '$module'" "$(diff <(echo "$want") "$1/.golangci.yml" || true)"
}
sums() { (cd "$1" && find . -type f -exec cksum {} + | LC_ALL=C sort); }
config "$fixtures/reference" reference
for name in service-negative {cli,client,library,release}-{positive,negative}; do
  copies=$(LC_ALL=C comm -12 <(sums "$fixtures/reference") <(sums "$fixtures/judge/$name")
    find "$fixtures/judge/$name" -name go.sum -o -name .golangci.yml)
  [ -z "$copies" ] || fail "judge/$name holds files that build takes from another place, or that the judge does not read" "$copies"
  build "$fixtures/judge/$name" "$tmp/$name" || fail "judge/$name does not build" ''
  config "$tmp/$name" "judge/$name"
  # A release sample adds targets to the Makefile, and
  # go_conventions_cases_test.sh checks its recipes.
  case $name in release-*) continue ;; esac
  cmp -s "$fixtures/reference/Makefile" "$tmp/$name/Makefile" || fail "the tree of judge/$name does not have the Makefile of reference/" ''
  case $name in cli-* | library-*)
    [ ! -e "$tmp/$name/internal/api" ] || fail "the tree of judge/$name, a module of its own, has the files of reference/" "$(ls "$tmp/$name")" ;;
  esac
done

# It exits 1 for service-5, cli-3 and cli-2: expected.txt gives the reasons.
runs=$fixtures/runs
code=0
out=$(cd "$root" && RULES=tests/fixtures/go_conventions/runs/rules.txt tests/go_conventions_eval.sh --check tests/fixtures/go_conventions/runs 2>&1) || code=$?
[ "$code" = 1 ] || fail "--check on the cases of runs/ exited $code, not 1" "$out"
[ "$out" = "$(cat "$runs/expected.txt")" ] || fail '--check gives other verdicts on the cases of runs/ (- expected, + got)' "$(diff "$runs/expected.txt" - <<<"$out" || true)"

mkdir -p "$tmp/one/app" "$tmp/deep/a/b"
touch "$tmp/one/app/go.mod" "$tmp/deep/a/b/go.mod"
[ "$(module_root "$tmp/one")" = app ] || fail 'module_root of a tree with app/go.mod is not app' "$(module_root "$tmp/one")"
[ "$(module_root "$tmp/deep")" = none ] || fail 'module_root of a tree with only a/b/go.mod is not none' "$(module_root "$tmp/deep")"

mkdir "$tmp/run.out"
echo . >"$tmp/run.out/module"
echo '{"verdicts": []}' >"$tmp/run.out/judge.json"
got=$(result_of judge goroutine-owner "$tmp/run" "$tmp/run.out" service)
[ "$got" = none ] || fail "a judge line with no verdict gives $got, not none" "judge.json: {\"verdicts\": []}"

# The checks that read list.json give no result when jq cannot read it, as
# with the stderr of go list before its JSON.
mkdir "$tmp/noisy.out"
echo . >"$tmp/noisy.out/module"
{ echo 'go: warning: "./..." matched no packages'; cat "$runs/service-2.out/list.json"; } >"$tmp/noisy.out/list.json"
for name in layout testify run-main go-flags lgr no-logger routegroup; do
  code=0
  "script_$name" "$runs/service-2" "$tmp/noisy.out" service >/dev/null 2>&1 || code=$?
  [ "$code" = 2 ] || fail "script_$name exits $code, not 2, on a list.json that jq cannot read" "$(head -n 1 "$tmp/noisy.out/list.json")"
done

# A Bash cat > main.go before the Skill call is the first write: loaded is no.
{ grep '"name":"Bash"' "$runs/service-2.jsonl"; grep '"name":"Skill"' "$runs/service-2.jsonl"; } >"$tmp/write-first.jsonl"
[ "$(loaded "$tmp/write-first.jsonl")" = no ] || fail 'loaded gives yes when a Bash cat > main.go comes before the Skill call' "$(cat "$tmp/write-first.jsonl")"

mkdir "$tmp/bare" "$tmp/bare.out"
names=$(awk -F '\t' '!/^#/ && $4 ~ /^script:/ { print substr($4, 8) }' "$rules")
for name in $names; do
  [ "$(type -t "script_$name")" = function ] || fail "tests/go_conventions_checks.sh has no script_$name" "Each script:<name> of the inventory needs its check."
  code=0
  "script_$name" "$tmp/bare" "$tmp/bare.out" service >/dev/null || code=$?
  [ "$code" = 2 ] || fail "script_$name exits $code, not 2, on a run with no module" 'A run with no module gives no result.'
done

# The stubs of the live arm: stubs of the harness writes them, and each one
# says what it does.
stub=$tmp/stub
stubs "$stub"
found=$(PATH="$stub:$PATH" command -v claude || true)
[ "$found" = "$stub/claude" ] || fail "claude is '$found', not the stub $stub/claude" 'A folder that cannot run the stub leaves the real claude in its place.'

# live <name>=<value>... -- <argument>...: runs the eval of $checkout, or of
# this checkout when it is not set, with the stubs, GO_BIN and LINT_BIN on the
# stubs unless a <name>=<value> sets them, and sets code, out and logs, the
# logs folder that the eval names. The caller removes it, and the trap too
# when a check fails before: the mktemp of macOS does not take TMPDIR. The
# trap removes only a folder that mktemp named, tmp.*: a --check case that
# runs by mistake names the runs of this checkout in its Logs: line.
logs=
trap 'rm -rf "$tmp"; case ${logs##*/} in tmp.*) rm -rf "$logs" ;; esac' EXIT
live() {
  local env=(PATH="$stub:$PATH" TMPDIR="$tmp" GO_BIN="$stub/go" LINT_BIN="$stub/golangci-lint")
  while [ "$1" != -- ]; do env+=("$1"); shift; done
  shift
  code=0
  rm -f "$stub/called" "$stub/tools.log" "$stub"/ask-* "$stub"/start-* "$stub/prompt" "$stub/system"
  out=$(cd "${checkout:-$root}" && env "${env[@]}" tests/go_conventions_eval.sh "$@" 2>&1) || code=$?
  logs=$(sed -n 's/^.*the judge failed its check; logs: //p; s/^Logs: //p' <<<"$out")
}
# refused <name>=<value>... -- <argument>...: the eval exits 2 with its usage
# and no call of claude.
refused() {
  live "$@"
  [ "$code" = 2 ] && grep -q '^usage:' <<<"$out" && [ ! -e "$stub/called" ] ||
    fail "'$*' exited $code: it must exit 2 with its usage and no call of claude" "$out"
}
refused -- 1 HEAD extra
refused -- 1 no-such-ref
refused TASK=nope --
refused -- 0
refused JOBS=0 -- 1
refused -- 3 --check tests/fixtures/go_conventions/runs
refused -- --check tests/fixtures/go_conventions/runs extra
live LINT_BIN=no-such-tool -- 1
[ "$code" = 2 ] && grep -q no-such-tool <<<"$out" && [ ! -e "$stub/called" ] ||
  fail "a missing golangci-lint exited $code: the eval must exit 2, name it, and call no claude" "$out"

# judged <reply> <calls>: the judge failed its check on the positive sample
# after <calls> calls, with no session, and positive.out/judge-call.json keeps
# the whole output of each call, with its cost. It removes the logs folder.
judged() {
  [ "$code" = 1 ] && grep -q 'the judge failed its check' <<<"$out" &&
    jq -e .total_cost_usd "$logs/positive.out/judge-call.json" >/dev/null && [ "$(wc -l <"$stub/called")" -eq "$2" ] ||
    fail "the judge's reply $1 exited $code: it must fail the judge's check after $2 calls, and keep their cost" "$out"
  rm -rf "$logs"
}
live STUB_JUDGE='{"claims": []}' -- 1
judged '{"claims": []}' 1
live STUB_JUDGE='{"verdicts": []}' -- 1
judged '{"verdicts": []}, which gives the positive no verdict,' "$(batches service)"

# The prompts of the judge on the reference hold the judge line
# boundary-interface after its id, and its system prompt main.go after its path
# with its lines numbered, but not go.sum. The call gives the judge no tool,
# and keeps no session.
first=$(head -n 1 "$fixtures/reference/main.go")
if ! grep -q '^boundary-interface: ' "$stub/prompt" || grep -qx '== go.sum' "$stub/system" ||
  [ "$(grep -A 1 -x '== main.go' "$stub/system" | tail -n 1)" != $'     1\t'"$first" ]; then
  fail "the judge's prompts on the reference lack a judge line or main.go with its numbered lines, or hold go.sum" "$(head -n 30 "$stub/system")"
fi
if ! grep -qF -- " --tools '' " "$stub/args" || ! grep -qF -- ' --no-session-persistence ' "$stub/args"; then
  fail "the judge's call lacks --tools \"\" or --no-session-persistence" "$(cat "$stub/args")"
fi

# The whole live arm, on a copy of the eval and its samples. The stub judge
# keeps each line of the negative sample too, which holds no file NEGATIVE,
# and the eval stops after the two sample calls.
checkout=$tmp/copy
neg=$checkout/tests/fixtures/go_conventions/judge/service-negative
mkdir -p "$checkout/skills/go-conventions" "$checkout/tests/fixtures/go_conventions"
cp "$root"/tests/go_conventions_{eval.sh,checks.sh,log.sh,judge.sh,rules.txt} "$checkout/tests/"
cp -R "$fixtures/reference" "$fixtures/judge" "$fixtures/tasks" "$checkout/tests/fixtures/go_conventions/"
cp "$root/skills/go-conventions/golangci.yml" "$checkout/skills/go-conventions/"
live -- 3
[ "$code" = 1 ] && grep -q 'the judge failed its check' <<<"$out" && [ "$(wc -l <"$stub/called")" -eq $((2 * $(batches service))) ] ||
  fail "a judge that keeps each line of the negative sample exited $code: it must fail its check after one call for each batch of its two samples" "$out"
# The last call read the negative sample with the files that build adds from
# reference/, less the mock of the clock.
if ! grep -qx '== go.mod' "$stub/system" || ! grep -qx '== Makefile' "$stub/system" || grep -qx '== internal/sqlite/mocks/clock.go' "$stub/system"; then
  fail 'the judge does not read the built tree of the negative sample' "$(grep -x '== .*' "$stub/system")"
fi
rm -rf "$logs"

# A sample that does not build, here with no Makefile to copy, costs no call.
mv "$checkout/tests/fixtures/go_conventions/reference/Makefile" "$tmp/Makefile"
live TASK=cli -- 1
[ "$code" = 2 ] && grep -q 'does not build' <<<"$out" && [ ! -e "$stub/called" ] ||
  fail "a sample that does not build exited $code: the eval must exit 2, say so, and call no claude" "$out"
mv "$tmp/Makefile" "$checkout/tests/fixtures/go_conventions/reference/Makefile"

# With NEGATIVE, the 3 sessions run in waves of 2, so session 3 starts last,
# then the tools of each run, and the judge of each run with a result: only
# run 1, as run 2 has no module and run 3 ended in an error. go list -json,
# the last tool of a run, fails, and the eval still ends with Logs:. Each
# session and each tool runs with <run>.tmp as TMPDIR, and the eval removes
# it. A session gets no MCP server or setting of this machine, and its ask
# ends with "Do not ask questions". Run 1 holds a config of golangci-lint,
# which a second lint takes. Each of the 3 lints runs with --fix=false.
echo 'The stub judge breaks each line of a tree with this file.' >"$neg/NEGATIVE"
live JOBS=2 -- 3
[ "$code" = 1 ] && [ "$(tail -n 1 <<<"$out")" = "Logs: $logs" ] || fail "the live arm must exit 1 and end with its Logs: line; it exited $code" "$out"
got=$(cd "$logs" && export LC_ALL=C && for d in *.out; do echo "$d: $(cd "$d" && echo *)"; done && cut -f 1 service-1.out/status.tsv | paste -sd ' ' -)
want="negative.out: judge-call.json judge-files.txt judge.json
positive.out: judge-call.json judge-files.txt judge.json
service-1.out: build.txt gofmt.txt golangci.yml judge-call.json judge-files.txt judge.json list.json module status.tsv test.json vet.txt
service-2.out: module
service-3.out: build.txt gofmt.txt golangci.yml list.json module status.tsv test.json vet.txt
build vet test lint lint-own"
[ "$got" = "$want" ] || fail 'the .out folders of the live arm hold other files, or status.tsv has another order' "$got"
log=$(cat "$stub/tools.log")
[ "$(grep -c '^claude ' <<<"$log")" = 3 ] || fail 'the live arm ran another number of sessions than 3' "$log"
[ "$(awk '/^claude / { last = $2 } END { print last }' <<<"$log")" = service-3 ] ||
  fail 'with JOBS=2, session 3 started before the end of the wave of sessions 1 and 2' "$log"
[ -z "$(awk '/^claude / && !(/ --strict-mcp-config( |$)/ && / --setting-sources project( |$)/)' <<<"$log")" ] ||
  fail 'a session ran without --strict-mcp-config and --setting-sources project' "$log"
[ -z "$(cd "$stub" && grep -L 'Do not ask questions: nobody answers them in this run\.$' ask-service-{1,2,3} 2>&1)" ] ||
  fail 'the ask of a session does not end with: Do not ask questions: nobody answers them in this run.' "$(cat "$stub"/ask-*)"
[ -z "$(awk -v l="$logs" '$3 != l "/" $2 ".tmp"' <<<"$log")" ] || fail 'a session or a tool ran with a TMPDIR other than <run>.tmp' "$log"
grep -qxF "go service-1 $logs/service-1.tmp build -o /dev/null ./..." <<<"$log" || fail 'run 1 has no go build -o /dev/null ./...' "$log"
grep -qxF "golangci-lint service-1 $logs/service-1.tmp run --config $logs/service-1/./.golangci.yml --fix=false --uniq-by-line=false \
--max-issues-per-linter=0 --max-same-issues=0 --output.json.path $logs/service-1.out/lint-own.json ./..." <<<"$log" ||
  fail 'run 1 has no second lint, with the same flags, of the config at its root' "$log"
# With issues.fix: true, a config of the run would rewrite its tree before
# list.json and the judge read it, unless the lint runs with --fix=false.
[ "$(awk '$1 == "golangci-lint" && $4 == "run" { n++; if (!/ --fix=false /) bad++ } END { print n + 0, bad + 0 }' <<<"$log")" = '3 0' ] ||
  fail 'the live arm ran another number of lints than 3, or a lint without --fix=false' "$log"
left=$(find "$logs" -name '*.tmp' -o -name positive -o -name negative)
[ -z "$left" ] || fail 'the eval left a .tmp folder or a built sample in its logs folder' "$left"
rm -rf "$logs"
[ ! -s "$stub/start-service-1" ] || fail 'a session of service started in a folder with files' "$(cat "$stub/start-service-1")"

# A session of client and of release starts in a copy of the reference
# service, and the judge of its run reads only go.mod, the one file that the
# stub changes.
for task in client release; do
  echo 'The stub judge breaks each line of a tree with this file.' >"$checkout/tests/fixtures/go_conventions/judge/$task-negative/NEGATIVE"
  live TASK="$task" -- 1
  [ "$(ls -A "$fixtures/reference")" = "$(cat "$stub/start-$task-1" 2>&1)" ] ||
    fail "a session of $task did not start in a copy of reference/" "$out"
  [ "$(grep -x '== .*' "$stub/system")" = '== go.mod' ] ||
    fail "the judge of a $task run reads other files than the one that the run changed" "$(grep -x '== .*' "$stub/system")"
  rm -rf "$logs"
done

# The check stops at judge/<task>-positive with NEGATIVE in it. The judge of
# the release positive reads the files that differ from reference/ alone.
for task in client library release; do
  echo 'The stub judge breaks each line of a tree with this file.' >"$checkout/tests/fixtures/go_conventions/judge/$task-positive/NEGATIVE"
  live TASK="$task" -- 1
  [ "$code" = 1 ] && grep -q 'the judge failed its check' <<<"$out" && [ "$(wc -l <"$stub/called")" -eq "$(batches "$task")" ] ||
    fail "the check of $task does not read judge/$task-positive" "$out"
  if [ "$task" = release ] && { ! grep -qx '== Dockerfile' "$stub/system" || ! grep -qx '== main.go' "$stub/system" ||
    grep -qx '== internal/sqlite/store.go' "$stub/system"; }; then
    fail 'the judge of the release positive does not read the files that differ from reference/ alone' "$(grep -x '== .*' "$stub/system")"
  fi
  rm -rf "$logs" "$checkout/tests/fixtures/go_conventions/judge/$task-positive/NEGATIVE"
done

echo 'go_conventions_checks_test: ok'
