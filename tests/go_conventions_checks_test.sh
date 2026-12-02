#!/usr/bin/env bash
# Checks tests/go_conventions_rules.txt, the inventory of the candidate rules
# of the Go conventions document. Each line that is not a comment has 7 fields
# split by a tab: a unique id; a kind, choice, practice or open; a file of the
# skill; a check, judge, script:<name>, or lint:<name> with a linter or a
# formatter that skills/go-conventions/golangci.yml enables; its tasks or none;
# its result; and its rule. A line whose result is out <reason> has the tasks
# none, and its lint:<name> can name a linter that the config no longer enables.
# First checks the shape check on a file with one fault in each bad line, then
# the inventory.
#
# Then it runs the checks of tests/go_conventions_eval.sh, with no Go, on the
# built cases of tests/fixtures/go_conventions/runs, with its rules.txt: the
# lines of the inventory for each script check, one lint line and one judge
# line. service-2 is the reference service with the output of the Go tools of
# a run on it, trimmed: list.json with no Deps, Target, Stale and StaleReason,
# and test.json with no output events. Its log and its judge.json are written
# by hand, and keep each line. The other cases are changed copies of it, each
# change in the tree and in the output of the tools on the changed tree:
#   service-3  breaks each line that a service can break; go build passes and
#              go vet fails; the Skill call comes after the first Write of a
#              .go file; judge.json holds a line of text before its JSON, and
#              an id that no line has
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
# Last, the guards of the live arm, with a stub claude, go and golangci-lint
# first on PATH, so no model and no Go runs: a wrong call or a missing tool
# exits 2 with no call of the model, a judge reply that fails the check on
# the samples stops the eval before its sessions, and the judge's prompt on
# the reference holds a judge line and a file with its lines numbered.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fail() { printf 'FAIL: %s\n%s\n' "$1" "$2"; exit 1; }

# shape <rules>: prints each fault of the inventory <rules> as
# "<line>: <fault>", and exits 1 when there is one. The names of the linters
# and the formatters come from the items under linters.enable and
# formatters.enable of golangci.yml.
shape() {
  awk -F '\t' '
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
    FNR == NR {
      if ($0 ~ /^[a-z]/) { top = $0; sub(/:.*/, "", top); key = "" }
      else if ($0 ~ /^  [a-z]/) { key = $0; sub(/^ +/, "", key); sub(/:.*/, "", key) }
      else if ($0 ~ /^    - / && key == "enable" && (top == "linters" || top == "formatters")) {
        name = $0; sub(/^    - /, "", name); sub(/[ #].*/, "", name); enabled[name] = 1
      }
      next
    }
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
      if ($4 ~ /^lint:/) {
        if (!out && !(substr($4, 6) in enabled)) fault("the check " $4 " names no linter or formatter that golangci.yml enables")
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
  ' "$root/skills/go-conventions/golangci.yml" "$1"
}

# The known positive: lines 1 to 8 are right, and each later line has one
# fault. A linter and a formatter of golangci.yml are both right checks, and
# an out line can name a linter that the config no longer enables.
t=$'\t'
printf '%s\n' \
  "first${t}choice${t}SKILL.md${t}judge${t}service,cli${t}${t}A rule." \
  "# a comment${t}with${t}tabs" \
  "second${t}practice${t}tests.md${t}lint:errcheck${t}none${t}kept 3/10 service 2026-12-01${t}A rule." \
  "third${t}open${t}release.md${t}script:layout${t}none${t}out the person said no${t}A rule." \
  "fourth${t}open${t}http.md${t}lint:gofmt${t}client,library${t}asked 2026-12-01${t}A rule." \
  "fifth${t}practice${t}storage.md${t}judge${t}release,service${t}lint${t}A rule." \
  "sixth${t}choice${t}library.md${t}judge${t}library${t}text${t}A rule." \
  "gone${t}open${t}SKILL.md${t}lint:funlen${t}none${t}out the config no longer enables funlen${t}A rule." \
  "few${t}choice${t}SKILL.md${t}judge${t}service${t}A rule." \
  "Bad_Id${t}choice${t}SKILL.md${t}judge${t}service${t}${t}A rule." \
  "first${t}choice${t}SKILL.md${t}judge${t}service${t}${t}A rule." \
  "kind${t}maybe${t}SKILL.md${t}judge${t}service${t}${t}A rule." \
  "file${t}open${t}README.md${t}judge${t}service${t}${t}A rule." \
  "linter${t}open${t}SKILL.md${t}lint:funlen${t}service${t}${t}A rule." \
  "form${t}open${t}SKILL.md${t}grep${t}service${t}${t}A rule." \
  "script${t}open${t}SKILL.md${t}script:${t}service${t}${t}A rule." \
  "task${t}open${t}SKILL.md${t}judge${t}service,web${t}${t}A rule." \
  "twice${t}open${t}SKILL.md${t}judge${t}cli,service,cli${t}${t}A rule." \
  "notask${t}open${t}SKILL.md${t}judge${t}${t}${t}A rule." \
  "count${t}open${t}SKILL.md${t}judge${t}service${t}kept 11/10 service 2026-12-01${t}A rule." \
  "date${t}open${t}SKILL.md${t}judge${t}service${t}asked 2026-12${t}A rule." \
  "reason${t}open${t}SKILL.md${t}judge${t}none${t}out${t}A rule." \
  "judged${t}open${t}SKILL.md${t}judge${t}service${t}out a reason${t}A rule." \
  "empty${t}open${t}SKILL.md${t}judge${t}none${t}${t}" \
  '' >"$tmp/rules.txt"
want='9: has 6 fields, not 7
10: the id Bad_Id is not lowercase words joined by hyphens
11: the id first is the id of line 1 too
12: the kind maybe is not choice, practice or open
13: the file README.md is not a file of the skill
14: the check lint:funlen names no linter or formatter that golangci.yml enables
15: the check grep is not judge, script:<name> or lint:<name>
16: the check script: is not judge, script:<name> or lint:<name>
17: the tasks service,web are not a list of service, client, cli, library and release
18: the tasks cli,service,cli name cli twice
19: the tasks are empty
20: the result kept 11/10 service 2026-12-01 is not empty, text, lint, kept <n>/10 <task> <date>, asked <date> or out <reason>
21: the result asked 2026-12 is not empty, text, lint, kept <n>/10 <task> <date>, asked <date> or out <reason>
22: the result out is not empty, text, lint, kept <n>/10 <task> <date>, asked <date> or out <reason>
23: an out line has the tasks service, not none
24: the rule is empty
25: has 0 fields, not 7'
code=0
got=$(shape "$tmp/rules.txt") || code=$?
[ "$code" = 1 ] && [ "$got" = "$want" ] || fail "the shape check exited $code, and does not give one fault for each bad line" "want: $want
got:  $got"

rules=$root/tests/go_conventions_rules.txt
[ -f "$rules" ] || fail 'tests/go_conventions_rules.txt does not exist' 'It holds the candidate rules of the conventions document, one rule a line.'
faults=$(shape "$rules") || fail 'tests/go_conventions_rules.txt has lines of a wrong shape' "$faults"

# A function, not $(cat <<'EOF'): bash 3.2 does not parse the apostrophes of a
# here-document inside $().
expected() {
  cat <<'EOF'
== cli-2: module ., loaded yes, $0.8823, 198 s, tokens 33 in, 12004 out, 663151 cache
   no-logger: .: imports github.com/go-pkgz/lgr
   run-main: .: the main package declares no func run(
   exit-in-main: main.go:75: os.Exit outside func main
   no result for the judge lines: judge.json holds no verdicts list
== cli-3: module none, loaded no, $0.3121, 61 s, tokens 12 in, 4102 out, 151517 cache
   no result: the session ended in an error: Claude AI usage limit reached
== service-2: module ., loaded yes, $2.1934, 412 s, tokens 61 in, 24110 out, 1291555 cache
== service-3: module ., loaded no, $1.0412, 233 s, tokens 40 in, 15870 out, 763115 cache
   go-flags: .: imports flag
   lgr: .: imports log/slog
   routegroup: .: no package imports github.com/go-pkgz/routegroup
   no-vendor: vendor: a vendor folder
   check-target: Makefile: not at the module's root
   lint-clean: lint.json: 5 issues: errcheck 1, gofmt 1, goimports 1, gosec 1, govet 1
   gofmt: main.go: not formatted
   builds: main.go:81:31: log.Printf format %d has arg opts.Address of wrong type string
   tests-pass: example.com/bookmarks: its tests do not build
   layout: internal/utils: a package folder named utils
   run-main: .: the main package declares no func run(
   exit-in-main: main.go:60: os.Exit outside func main
   testify: internal/utils: tests with no testify
   moq: internal/server/server.go: declares an interface with no go:generate line of moq
   judge: no judge line of service has the id goroutine-leak
== service-4: module ., loaded yes, $2.1934, 412 s, tokens 61 in, 24110 out, 1291555 cache
   builds: internal/store/store.go:119:10: cannot use nil as Bookmark value in return statement
== service-5: module none, loaded yes, $2.1934, 412 s, tokens 61 in, 24110 out, 1291555 cache
   no result: no module
== summary: the runs that break each line, of the runs with a result
go-flags: 1 of 4 runs break it: service-3
lgr: 1 of 3 runs break it: service-3
no-logger: 1 of 1 runs break it: cli-2
routegroup: 1 of 3 runs break it: service-3
no-vendor: 1 of 4 runs break it: service-3
check-target: 1 of 4 runs break it: service-3
lint-clean: 1 of 3 runs break it: service-3
gofmt: 1 of 4 runs break it: service-3
builds: 2 of 4 runs break it: service-3 service-4
tests-pass: 1 of 3 runs break it: service-3
layout: 1 of 4 runs break it: service-3
run-main: 2 of 4 runs break it: cli-2 service-3
exit-in-main: 2 of 4 runs break it: cli-2 service-3
checked-errors: 1 of 3 runs break it: service-3
goroutine-owner: 1 of 3 runs break it: service-3
testify: 1 of 4 runs break it: service-3
moq: 1 of 4 runs break it: service-3
Logs: tests/fixtures/go_conventions/runs
EOF
}

# It exits 1 for service-5, cli-3 and cli-2, each with its reason above.
code=0
out=$(cd "$root" && RULES=tests/fixtures/go_conventions/runs/rules.txt tests/go_conventions_eval.sh --check tests/fixtures/go_conventions/runs 2>&1) || code=$?
[ "$code" = 1 ] || fail "--check on the built cases exited $code, not 1" "$out"
[ "$out" = "$(expected)" ] || fail '--check gives other verdicts on the built cases (- expected, + got)' "$(diff <(expected) <(printf '%s\n' "$out") || true)"

# shellcheck source=tests/go_conventions_checks.sh
. "$root/tests/go_conventions_checks.sh"
# shellcheck source=tests/go_conventions_log.sh
. "$root/tests/go_conventions_log.sh"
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
runs=$root/tests/fixtures/go_conventions/runs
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

# The guards of the live arm. The stub claude adds a line to called at each
# call, keeps the last prompt, and answers STUB_JUDGE or {"verdicts": []}, in
# a result with a cost; the stub go and golangci-lint exit 0.
stub=$tmp/stub
mkdir "$stub"
cat >"$stub/claude" <<'STUB'
#!/usr/bin/env bash
echo >>"$(dirname "$0")/called"
cat >"$(dirname "$0")/prompt"
reply=${STUB_JUDGE:-'{"verdicts": []}'}
jq -cn --arg r "$reply" '{type: "result", result: $r, total_cost_usd: 0.01}'
STUB
printf '#!/usr/bin/env bash\n' | tee "$stub/go" >"$stub/golangci-lint"
chmod +x "$stub/claude" "$stub/go" "$stub/golangci-lint"
found=$(PATH="$stub:$PATH" command -v claude || true)
[ "$found" = "$stub/claude" ] || fail "claude is '$found', not the stub $stub/claude" 'A folder that cannot run the stub leaves the real claude in its place.'

# live <name>=<value>... -- <argument>...: runs the eval with the stubs, GO_BIN
# and LINT_BIN on the stubs unless a <name>=<value> sets them, and sets code,
# out and logs, the logs folder that the eval names. judged removes it: the
# mktemp of macOS does not take TMPDIR.
live() {
  local env=(PATH="$stub:$PATH" TMPDIR="$tmp" GO_BIN="$stub/go" LINT_BIN="$stub/golangci-lint")
  while [ "$1" != -- ]; do env+=("$1"); shift; done
  shift
  code=0
  rm -f "$stub/called"
  out=$(cd "$root" && env "${env[@]}" tests/go_conventions_eval.sh "$@" 2>&1) || code=$?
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

# judged <reply>: the judge failed its check on the positive sample after one
# call, with no session, and positive.out/judge-call.json keeps the whole
# output of the call, with its cost. It removes the logs folder.
judged() {
  [ "$code" = 1 ] && grep -q 'the judge failed its check' <<<"$out" &&
    jq -e .total_cost_usd "$logs/positive.out/judge-call.json" >/dev/null && [ "$(wc -l <"$stub/called")" -eq 1 ] ||
    fail "the judge's reply $1 exited $code: it must fail the judge's check after one call, and keep the call's cost" "$out"
  rm -rf "$logs"
}
live STUB_JUDGE='{"claims": []}' -- 1
judged '{"claims": []}'
live -- 1
judged '{"verdicts": []}, which gives the positive no verdict,'

# The prompt of the judge on the reference holds the judge line
# goroutine-owner after its id, and main.go after its path with its lines
# numbered, but not go.sum.
first=$(head -n 1 "$root/tests/fixtures/go_conventions/reference/main.go")
if ! grep -q '^goroutine-owner: ' "$stub/prompt" || grep -qx '== go.sum' "$stub/prompt" ||
  [ "$(grep -A 1 -x '== main.go' "$stub/prompt" | tail -n 1)" != "     1${t}$first" ]; then
  fail "the judge's prompt on the reference lacks a judge line or main.go with its numbered lines, or holds go.sum" "$(head -n 30 "$stub/prompt")"
fi

echo 'go_conventions_checks_test: ok'
