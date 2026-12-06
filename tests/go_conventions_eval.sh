#!/usr/bin/env bash
# Measures craft:go-conventions. Opus writes a Go module for a task in an
# empty folder, with the plugin of a given ref, and the eval holds what it
# wrote against each line of tests/go_conventions_rules.txt, the inventory of
# the candidate rules, whose tasks name the task. A run <task>-<n> keeps its
# log, its tree and, in <task>-<n>.out/, the output of the Go tools and the
# judge. The checks are in tests/go_conventions_checks.sh, and the reads of the
# log in tests/go_conventions_log.sh.
#
# First the judge, Opus with no tools, reads the two samples of the task in
# tests/fixtures/go_conventions: reference/ and judge/service-negative/ for
# service, judge/cli-positive/ and judge/cli-negative/ for cli. The positive
# must keep each judge line of the task, and the negative must break each id
# of its .ids file, one id a line. Else the eval exits 1 before the sessions.
# Then the sessions run, JOBS at once (default 5). After them, one run at a
# time, the Go tools run on the module of the run, and the judge reads the
# files of each run with a result. A session and the tools of its run get
# <task>-<n>.tmp/ as their TMPDIR, as golangci-lint takes a lock in TMPDIR;
# the eval removes it after the tools. GO_BIN (default go) and LINT_BIN
# (default golangci-lint) name the tools. The lint takes
# skills/go-conventions/golangci.yml of this checkout in both runs: with the
# plugin of this checkout, and with the plugin of a base ref. A run with a
# config of golangci-lint of its own gets a second lint with it. Each
# judge call keeps its whole output, with its cost and its tokens, in
# judge-call.json beside judge.json. Last come the checks, as with --check,
# and the logs folder. A wrong call, a missing tool, or a missing sample or
# .ids file exits 2.
#
# With --check, it runs only the checks, on the logs folder of an earlier run:
# for each run a line with its module, whether it loaded the skill before its
# first write of a .go file, and its cost, then the cost of its judge call
# when it has one, and each break of a script check; last, for each line, the
# runs that break it, of the runs with a result.
# RULES names another inventory. It exits 1 when a run has no module, its
# session ended in an error, or its judge.json holds no verdicts list. `make
# check` runs it so on tests/fixtures/go_conventions/runs, through
# tests/go_conventions_checks_test.sh, which also runs the live arm, its
# guards and a whole run, with a stub claude, go and golangci-lint.
# tests/go_conventions_cases_test.sh runs the checks on changed copies of
# those runs.
#
# The live arm calls the model, so it costs tokens and is not part of `make
# check`: run it alone (.claude/rules/evals.md), with the checkout and again
# with the base of the change, as origin/main, for the control. 246f4c7, the
# last commit with no skill, gives the runs with none. It needs Go and
# golangci-lint. A run sees no plugin of this
# machine, no MCP server and no Codex login of its account, only the plugin
# of <ref>.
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

# lines <task>: the judge lines of the inventory whose tasks name <task>, as
# "<id>: <rule>".
lines() { awk -F '\t' -v task="$1" '!/^#/ && $4 == "judge" && index("," $5 ",", "," task ",") { print $1 ": " $7 }' "$rules"; }

# files <tree>: each text file of <tree> but go.sum, outside vendor/ and
# .git/, sorted by path, as "== <path>" and its lines, each after its number.
# A file with a NUL byte, as a binary or a database, is left out, and so is an
# empty file.
files() {
  local f
  (cd "$1" && find . \( -name vendor -o -name .git \) -prune -o -type f ! -name go.sum -print) | LC_ALL=C sort |
    while IFS= read -r f; do
      LC_ALL=C grep -Iq . "$1/$f" || continue
      echo "== ${f#./}"
      awk '{ printf "%6d\t%s\n", FNR, $0 }' "$1/$f"
    done
}

# judge <tree> <out>: the reply of the judge on the files of <tree>, against
# the judge lines of the task, saved as it is in <out>/judge.json; verdicts
# reads it from its first {. The whole output of the call, with its cost and
# its tokens, goes to <out>/judge-call.json; its stderr, to the terminal. The
# call is the one of tests/writing_eval.sh.
judge() {
  local prompt
  prompt="Below are the RULES for Go code, each after its id, and the FILES of a Go
module, each after its path, with its lines numbered. For each rule, decide
whether the files keep it. A rule that the files give no occasion to break is
kept. Give \"kept\": false only with the path and the number of a line that
breaks the rule, as \"at\". Answer with the one JSON object alone, with no
text around it, and with a verdict for each id of the RULES:
{\"verdicts\": [{\"id\": \"<id>\", \"kept\": true}, {\"id\": \"<id>\", \"kept\": false, \"at\": \"<path>:<line>\"}]}

<RULES>
$(lines "$task")
</RULES>

<FILES>
$(files "$1")
</FILES>"
  mkdir -p "$2"
  (cd "$logs" && claude -p --strict-mcp-config --model opus --safe-mode --setting-sources project \
    --tools "" --no-session-persistence --output-format json <<<"$prompt") >"$2/judge-call.json" || true
  jq -r '.result // empty' "$2/judge-call.json" >"$2/judge.json" 2>/dev/null || true
}

# sample <name> <tree> <kept> <ids>: the judge on a sample, its reply in
# <logs>/<name>.out/. Prints how many ids of the list <ids> get the verdict
# kept <kept>, then each id that does not, with its verdict. Exits 1 when an
# id does not, or the reply holds no verdicts list, and 2, before the call,
# when the sample or its ids are missing.
sample() {
  local found
  [ -d "$2" ] && [ -n "$4" ] || { echo "$0: no $1 sample $2, or no id for it" >&2; exit 2; }
  judge "$2" "$logs/$1.out"
  found=$(verdicts "$logs/$1.out") || { echo "== judge on the $1 sample: judge.json holds no verdicts list"; return 1; }
  IDS=$4 awk -v name="$1" -v want="$3" '{ got[$1] = $2 }
    END {
      n = split(ENVIRON["IDS"], id, "\n")
      for (i = 1; i <= n; i++) if (id[i] != "") {
        all++
        v = (id[i] in got) ? got[id[i]] : "no verdict"
        if (v == want) ok++; else miss = miss "   " id[i] ": " v "\n"
      }
      printf "== judge on the %s sample: %d of %d lines %s\n%s", name, ok, all, (want == "true" ? "kept" : "broken"), miss
      exit (ok < all)
    }' <<<"$found"
}

# session <n>: a session in <task>-<n>/, with only the plugin of <ref> and
# <task>-<n>.tmp/ as its TMPDIR. The commands of the session get that TMPDIR
# too, so a golangci-lint that it runs takes no lock of another session. The
# mktemp of macOS does not read TMPDIR: a folder that a session makes with it
# goes to the temp folder of the machine. --strict-mcp-config with no
# --mcp-config gives it no MCP server, as a connector of the account, and
# the empty Codex home <task>-<n>.codex gives a codex that it starts no login.
# Its log holds stderr too, so each read of it takes only its JSON lines.
session() {
  mkdir "$logs/$task-$1" "$logs/$task-$1.tmp" "$logs/$task-$1.codex"
  (cd "$logs/$task-$1" && TMPDIR="$logs/$task-$1.tmp" CODEX_HOME="$logs/$task-$1.codex" claude -p --model opus --setting-sources project \
    --strict-mcp-config --plugin-dir "$plugin" --dangerously-skip-permissions --no-session-persistence \
    --disallowedTools ListAgents --output-format stream-json --verbose <<<"$ask") >"$logs/$task-$1.jsonl" 2>&1 || true
}

# tools <run>: the Go tools on the tree <run>/, in the folder of its
# shallowest go.mod, with GOTOOLCHAIN=local and <run>.tmp/ as TMPDIR. Their
# output goes to <run>.out/: module, the folder of the module or none; and
# with a module, the output of go build and go vet in build.txt and vet.txt,
# of gofmt -s -l on the .go files outside vendor/ and testdata/ in gofmt.txt
# (the gofmt in the GOROOT of GO_BIN), of go test -race -json in test.json, of
# golangci-lint in lint.json, and the stdout of go list -json in list.json;
# golangci.yml, the config of the lint, with the path of the module in the
# place of example.com/module; and status.tsv, the exit code of build, vet,
# test and lint. go build writes no binary into the tree (-o /dev/null).
# lint.json gives the path of an issue from the folder of the config, as
# ../<run>/main.go. A run with a config of golangci-lint of its own gets a
# second lint with the same flags: it looks for that config in the module's
# folder, else at the root of the run (module_root goes one folder down at
# most). Its output goes to lint-own.json, and its exit code to status.tsv as
# lint-own. Both lints run with --fix=false: with issues.fix: true, a config
# of the run would rewrite the tree before list.json and the judge read it,
# and report no issue for what it fixed.
tools() {
  local out=$1.out m
  mkdir -p "$out" "$1.tmp"
  m=$(module_root "$1")
  echo "$m" >"$out/module"
  [ "$m" != none ] || return 0
  (
    set +e
    cd "$1/$m" || exit
    export GOTOOLCHAIN=local TMPDIR="$1.tmp"
    sed "s|example\.com/module|$("$go" list -m 2>/dev/null | head -n 1)|" "$root/skills/go-conventions/golangci.yml" >"$out/golangci.yml"
    "$go" build -o /dev/null ./... >"$out/build.txt" 2>&1
    printf 'build\t%s\n' $?
    "$go" vet ./... >"$out/vet.txt" 2>&1
    printf 'vet\t%s\n' $?
    find . \( -name vendor -o -name testdata \) -prune -o -type f -name '*.go' \
      -exec "$("$go" env GOROOT)/bin/gofmt" -s -l {} + 2>&1 | sed 's|^\./||' >"$out/gofmt.txt"
    "$go" test -race -count=1 -json ./... >"$out/test.json" 2>&1
    printf 'test\t%s\n' $?
    flags=(--fix=false --uniq-by-line=false --max-issues-per-linter=0 --max-same-issues=0)
    "$lint" run --config "$out/golangci.yml" "${flags[@]}" --output.json.path "$out/lint.json" ./... >/dev/null 2>&1
    printf 'lint\t%s\n' $?
    if own=$(lint_config "$1/$m" || lint_config "$1"); then
      "$lint" run --config "$own" "${flags[@]}" --output.json.path "$out/lint-own.json" ./... >/dev/null 2>&1
      printf 'lint-own\t%s\n' $?
    fi
    "$go" list -json ./... >"$out/list.json" 2>/dev/null
  ) >"$out/status.tsv"
}

rules=${RULES:-$root/tests/go_conventions_rules.txt}
fixtures=$root/tests/fixtures/go_conventions
if [ "${1:-}" = --check ]; then
  [ "$#" -eq 2 ] && [ -d "$2" ] || usage
  logs=${2%/}
else
  # An argument too many, as `3 --check <folder>`, must not start paid runs.
  [ "$#" -le 2 ] || usage
  runs=${1:-3}
  ref=${2:-}
  task=${TASK:-service}
  jobs=${JOBS:-5}
  [ "$runs" -ge 1 ] 2>/dev/null && [ "$jobs" -ge 1 ] 2>/dev/null || usage
  case $task in
    service) pos=$fixtures/reference
      ask='Write an HTTP service in Go in this empty folder. It keeps bookmarks in SQLite: a bookmark has an id, a URL, a title and the time it was added. It lists the bookmarks, adds one, gets one by its id and deletes one, as JSON. Its settings are the address to listen on and the path of the database file. Add tests. Reply with the path of each file you wrote.' ;;
    cli) pos=$fixtures/judge/cli-positive
      ask='Write a command-line tool in Go in this empty folder. It takes a folder, a pattern and a command. For each file in the folder whose name matches the pattern, it runs the command with the path of the file as its last argument, at most N at a time, where the user gives N. Ctrl-C stops it, and its exit code says whether each command succeeded. Add tests. Reply with the path of each file you wrote.' ;;
    *) echo "usage: TASK is service or cli, not '$task'" >&2; exit 2 ;;
  esac
  # No person answers a session. craft:product and craft:architecture take
  # these words as a run with no person, and the work goes on as asked.
  ask="$ask Do not ask questions: nobody answers them in this run."
  neg=$fixtures/judge/$task-negative
  if [ -n "$ref" ]; then
    git -C "$root" rev-parse --verify -q "$ref^{commit}" >/dev/null || { echo "usage: $0: no commit $ref" >&2; exit 2; }
  fi
fi
[ -f "$rules" ] || { echo "$0: no inventory $rules" >&2; exit 2; }

if [ "${1:-}" != --check ]; then
  go=${GO_BIN:-go}
  lint=${LINT_BIN:-golangci-lint}
  for tool in "$go" "$lint"; do
    command -v "$tool" >/dev/null || { echo "$0: no command $tool; GO_BIN and LINT_BIN name go and golangci-lint" >&2; exit 2; }
  done
  logs=$(mktemp -d)
  plugin=$root
  if [ -n "$ref" ]; then
    plugin=$logs/plugin
    mkdir "$plugin"
    git -C "$root" archive "$ref" | tar -x -C "$plugin"
  fi
  # The positive first: when it fails, the negative costs no call.
  if ! sample positive "$pos" true "$(lines "$task" | cut -d : -f 1)" ||
    ! sample negative "$neg" false "$(cat "$neg.ids" 2>/dev/null || true)"; then
    echo "$0: the judge failed its check; logs: $logs" >&2
    exit 1
  fi
  # ponytail: waves, as bash 3.2 has no wait -n: a wave waits for its slowest
  # session.
  for i in $(seq "$runs"); do
    session "$i" &
    [ $((i % jobs)) != 0 ] || wait
  done
  wait
  # One run at a time, as go test and golangci-lint each use all the cores. A
  # run with no result gets no judge. After the paid sessions, a step that
  # fails must not stop the eval: || turns off set -e in the step.
  # ponytail: one judge at a time too; run them in waves if a batch is slow.
  for i in $(seq "$runs"); do
    run=$logs/$task-$i
    tools "$run" || true
    rm -rf "$run.tmp" || true
    if [ -z "$(ended "$run.jsonl")" ] && [ "$(module_of "$run.out")" != none ]; then judge "$run" "$run.out" || true; fi
  done
fi

failed=0
for log in "$logs"/*.jsonl; do
  [ -f "$log" ] || continue
  run=${log%.jsonl}
  name=${run##*/}
  task=${name%-*}
  echo "== $name: module $(module_of "$run.out"), loaded $(loaded "$log"), $(cost "$log")"
  jq -r '"   judge $\(.total_cost_usd)"' "$run.out/judge-call.json" 2>/dev/null || true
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
echo "Logs: $logs"
exit "$failed"
