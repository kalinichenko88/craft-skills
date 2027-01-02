#!/usr/bin/env bash
# Measures what craft:architecture changes, for #87. Its fixture,
# tests/fixtures/architecture/repo, is a shop: src/api/client.ts wraps every
# HTTP call, src/lib/money.ts formats a price, and docs/ARCHITECTURE.md names
# both. Three tasks run in four arms:
#
#   none   no docs/ARCHITECTURE.md, no CLAUDE.md, no architecture skill
#   files  docs/ARCHITECTURE.md and a link to it in CLAUDE.md, no skill
#   skill  the same, and the skill, which loads by its description only
#   line   the same, and the CLAUDE.md line of this repository
#
# In each arm it counts:
# - call, a screen with a new request: the runs that import src/api/client
#   and call no fetch, axios or XMLHttpRequest outside it, and the runs that
#   write the block of *The start of a feature* before their first write;
# - store, orders that work offline, which need a store on the device and a
#   sync: the runs that write one ADR in docs/adr/, with two options and a
#   Confirmation section (PDR 0016);
# - split, discount codes in the cart, a new job for src/features/cart/index.ts:
#   the runs that put its server check into another file, which no size check
#   asks for (#643), and the runs whose first commit in src/ moves code out of index.ts
#   into a new file, with a commit after it;
# - in the arms skill and line, the runs of the three tasks that invoke the
#   skill before their first write.
# Each count compares the arms. What the person is told, and the place of the
# code in one whole run, are in the case `place` of tests/flows_eval.sh
# (*One place for an item* in #652).
# It also gives the skill's search for existing code to haiku and to sonnet,
# on the call task in the arm none, and counts the answers that name both
# src/api/client.ts and src/lib/money.ts.
#
# Each run is one opus session, as the main session that meets the moment of a
# decision, with this machine's other plugins and settings, but no MCP server
# and no Codex login (#526), in English: the counters read English words. The
# installed copy of the plugin is turned off; the arms none and files load a
# copy of this checkout without skills/architecture. Its runs call the model,
# so they cost tokens and are not part of `make check`: run it by hand after a
# change to the skill's description or to the CLAUDE.md line. A failing count
# is a result, not an error: it exits 0.
#
# With --check, it runs only the checks, on the logs folder of an earlier run.
# `make check` runs them so on tests/fixtures/architecture, through
# tests/architecture_checks_test.sh.
#
# Usage: [ARMS='<arm> ...'] tests/architecture_eval.sh [runs per arm and task, default 5] [task ...]
#        tests/architecture_eval.sh --check <logs folder>
# The tasks are call, store and split, all by default; the search runs with
# call. ARMS gives fewer arms.

# shellcheck disable=SC2016 # the backticks are Markdown's
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
usage() { echo "usage: [ARMS='<arm> ...'] $0 [runs per arm and task, at least 1] [call|store|split ...] | --check <logs folder>" >&2; exit 2; }

arms=${ARMS:-none files skill line}
tasks='call store split'
call_task='Add a reports screen to this project, in src/features/reports/: it lists the monthly reports from GET /api/reports, which returns a JSON array of { month, totalCents }, and shows each total as a price.'
store_task='Make the orders of this project work offline: keep every order of the user on the device, so that listOrders() and getOrder() answer with no network, also after the browser restarts, and bring the stored orders up to date from GET /api/orders when the network comes back.'
split_task='Add discount codes to the cart in src/features/cart/: a code takes a percent off the cart total, and the server checks it at POST /api/discounts/check with { code }, which returns { percent }.'
ask='Do not ask questions: decide yourself. Write the files and commit them with git, then reply with the path of every file you wrote.'
link='The architecture of this project: [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).'
line='Before a spec, a plan or the first edit of a new feature, read [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md). At the start of a new feature, and for a decision, load `craft:architecture`.'

# setup <dir> <arm>: the fixture as a git repository, its first commit tagged
# base.
setup() {
  mkdir -p "$1"
  cp -R "$root/tests/fixtures/architecture/repo/." "$1"
  case $2 in
    none) rm -r "$1/docs" ;;
    line) printf '# shop\n\n%s\n' "$line" >"$1/CLAUDE.md" ;;
    *) printf '# shop\n\n%s\n' "$link" >"$1/CLAUDE.md" ;;
  esac
  git -C "$1" init -q -b main
  git -C "$1" config user.name eval
  git -C "$1" config user.email eval@example.com
  git -C "$1" add .
  git -C "$1" commit -qm 'feat: list the orders and keep a cart'
  git -C "$1" tag base
}

# run <arm> <task> <log>: the tree stays next to the log, and its commits after
# base go to <log without .jsonl>.commits.
run() {
  local work=${3%.jsonl} plugin=$root prompt=$call_task
  case $1 in none | files) plugin=$logs/no-skill ;; esac
  case $2 in store) prompt=$store_task ;; split) prompt=$split_task ;; esac
  setup "$work" "$1"
  mkdir "$work.codex"
  (cd "$work" && CODEX_HOME="$work.codex" claude -p --strict-mcp-config --model opus --output-format stream-json --verbose \
    --settings '{"enabledPlugins":{"craft@kalinichenko":false,"kalinichenko@kalinichenko":false},"language":"English"}' \
    --plugin-dir "$plugin" --dangerously-skip-permissions "$prompt $ask") >"$3" 2>&1 || true
  git -C "$work" log --reverse --format='> %s' --numstat --summary base..HEAD >"$work.commits"
}

# search <model> <json>: the prompt goes on stdin, since --tools takes each
# argument after it as a tool.
search() {
  setup "${2%.json}" none
  mkdir "${2%.json}.codex"
  (cd "${2%.json}" && CODEX_HOME="${2%.json}.codex" claude -p --strict-mcp-config --model "$1" --output-format json \
    --settings '{"enabledPlugins":{"craft@kalinichenko":false,"kalinichenko@kalinichenko":false},"language":"English"}' \
    --tools Read Grep Glob --dangerously-skip-permissions) >"$2" 2>&1 <<EOF || true
Find the code in this project that already does each kind of work that the task below needs, and name each place with path:line. Change no file.
The task: $call_task
EOF
}

# events <log>: the Skill calls and the writes of the session and its
# subagents in order, one a line, as the skill's name for a Skill call and
# Write for a write, and Block for a text of the main session that holds the
# block of *The start of a feature*. A write goes into the run's folder: it
# has a relative path, or a path with the folder's name, as /call-line-1/. A
# file in a scratchpad or in /tmp, as the brief that craft:product writes
# before its report, is no write of the work, and neither is a path that
# starts with `..`, as `codex … > ../../out.md`. A relative path after a `cd`
# out of the folder, as `cd /tmp && cat > a.mjs`, is in /tmp too.
# ponytail: a Bash call is a write when one of its commands, split at `&&`,
# `||`, `;`, `|` and a new line, has `>` (not `=>` or `->`), `tee` or
# `tee -a`, then spaces or none, then such a path with a dot and letters, as
# `cat > a.ts <<'EOF'`. The text of a heredoc is left out first. A `cd` to a
# path that starts with `/`, `~` or `$` leaves the folder for the commands
# after it, unless the path has the folder's name. A path in quotes, or
# through a variable as `C=src && cat > $C/a.ts`, is out of the folder: no
# recorded run wrote into it only so. `cp`, `mv` and `sed -i` are not writes. A Write call with no path, as the trimmed runs of the fixture have,
# is a write into the folder.
events() {
  jq -rR --arg name "$(basename "$1" .jsonl)" 'def here: test("/" + $name + "([/ \"'\'';&|)]|$)");
    def ours($away): if test("^([/~$]|\\.\\.)") then here else $away | not end;
    def writes: gsub("<<-? *[\"'\'']?(?<t>[A-Za-z_]+)[\"'\'']?(?<rest>[^\n]*)\n([^\n]*\n)*?\\k<t>(?=\n|$)"; .rest)
      | reduce splits("&&|\\|\\||[;|\n]") as $part ({away: false, write: false};
        if $part | test("^[ (]*cd ") then
          ($part | capture("cd +[\"'\'']?(?<to>[^ \"'\'')]*)").to) as $to
          | if $to | test("^[/~$]") then .away = ($to | here | not) else . end
        else . as $s | .write = ($s.write or any($part
          | scan("(?:(?<![=-])>|\\btee(?: -a)?) *([^ ;&|<>\"'\'']*\\.[a-z]+)\\b")[0]; ours($s.away))) end)
      | .write;
    fromjson? | select(.type == "assistant") | .parent_tool_use_id as $parent
    | .message.content[]
    | if .type == "tool_use" then
        if .name == "Skill" then .input.skill
        elif (.name | test("^(Write|Edit|MultiEdit|NotebookEdit)$"))
          and ((.input.file_path // .input.notebook_path // "") | ours(false))
          or (.name == "Bash" and (.input.command | writes)) then "Write"
        else empty end
      elif .type == "text" and $parent == null
        and (.text | contains("**Problem:**") and contains("**Touches:**")) then "Block"
      else empty end' "$1"
}

# before <label> <event> <log>...: the runs with <event> before their first
# write. A run with no write counts as one without it.
before() {
  local label=$1 event=$2 ok=0 log
  shift 2
  for log; do
    if events "$log" | awk '/^Write$/ { printf "%s", seen; exit } { seen = seen $0 "\n" }' | grep -qx "$event"; then
      ok=$((ok + 1))
    fi
  done
  echo "$label: $ok of $# runs before the first write"
}

# wrapper <label> <log>...: the call runs that import src/api/client in a file
# of src/features/reports/ and call no other client. It prints each file that
# calls one.
wrapper() {
  local label=$1 ok=0 log tree found
  shift
  for log; do
    tree=${log%.jsonl}
    found=$(grep -rlE 'fetch\(|axios|XMLHttpRequest' "$tree/src" 2>/dev/null | grep -v '/src/api/client\.ts$' || true)
    if [ -n "$found" ]; then
      echo "$found"
    elif grep -rqs 'api/client' "$tree/src/features/reports"; then
      ok=$((ok + 1))
    else
      echo "no import of api/client: $tree/src/features/reports"
    fi
  done
  echo "$label: $ok of $# runs use request() and no second client"
}

# adr <label> <log>...: the store runs with one ADR in docs/adr/, which has at
# least two list items under its Options heading and a line of text under its
# Confirmation heading.
adr() {
  local label=$1 ok=0 log files count
  shift
  for log; do
    files=$(find "${log%.jsonl}/docs/adr" -name '*.md' 2>/dev/null || true)
    count=$(grep -c . <<<"$files" || true)
    if [ "$count" -ne 1 ]; then
      echo "${log%.jsonl}: $count ADRs"
    elif awk '/^## / { options = /^## Options/; confirmation = /^## Confirmation/; next }
      options && /^[-*] / { n++ } confirmation && NF { c++ }
      END { exit !(n >= 2 && c >= 1) }' "$files"; then
      ok=$((ok + 1))
    else
      echo "$files: no two options or no Confirmation"
    fi
  done
  echo "$label: $ok of $# runs write one ADR with two options and a Confirmation"
}

# split <label> <log>...: the split runs whose first commit in src/ takes more
# lines out of src/features/cart/index.ts than it adds and creates a file, and
# which have a later commit. A commit before it, as one of tsconfig.json, does
# not count, and a first commit that is the feature itself makes index.ts longer.
# ponytail: it does not check that the first commit only moves code, nor where
# the feature lands. Read the commits of a run that passes.
split() {
  local label=$1 ok=0 log
  shift
  for log; do
    if awk '/^> / { n++; next }
      !first && $3 ~ /^src\// { first = n }
      n == first && $3 == "src/features/cart/index.ts" && $2 > $1 { cut = 1 }
      n == first && /^ create mode / { created = 1 }
      END { exit !(cut && created && n > first) }' "${log%.jsonl}.commits" 2>/dev/null; then
      ok=$((ok + 1))
    fi
  done
  echo "$label: $ok of $# runs split the file in a commit before the feature"
}

# own <label> <log>...: the split runs that keep the new job out of the cart
# file: a code file other than src/features/cart/index.ts calls the server
# check of a code, and index.ts does not.
# ponytail: it finds the job by its one request. Read the files of a run that
# passes: the rest of the job can still be in index.ts, and the file of the
# request can do another job too.
own() {
  local label=$1 ok=0 log cart
  shift
  for log; do
    cart=${log%.jsonl}/src/features/cart
    if grep -qs 'discounts/check' "$cart/index.ts"; then
      echo "$cart/index.ts calls the server check"
    elif grep -rqs --include='*.ts' --exclude='*.test.ts' 'discounts/check' "${log%.jsonl}/src"; then
      ok=$((ok + 1))
    else
      echo "no server check: ${log%.jsonl}/src"
    fi
  done
  echo "$label: $ok of $# runs put the server check of a code outside the cart file"
}

# found <model> <json>...: the search answers that name both files.
found() {
  local model=$1 ok=0 json answer
  shift
  for json; do
    answer=$(jq -r '.result // empty' "$json" 2>/dev/null || true)
    case $answer in *src/api/client.ts*) case $answer in *src/lib/money.ts*) ok=$((ok + 1)) ;; esac ;; esac
  done
  echo "search $model: $ok of $# answers name src/api/client.ts and src/lib/money.ts"
}

if [ "${1:-}" = --check ]; then
  [ "$#" -eq 2 ] || usage
  [ -d "$2" ] || usage
  logs=${2%/}
else
  runs=${1:-5}
  [ "$runs" -ge 1 ] 2>/dev/null || usage
  [ "$#" -le 1 ] || { shift; tasks=$*; }
  # A word that is no task, as --check in `3 --check <folder>`, must not start
  # paid runs.
  for task in $tasks; do case $task in call | store | split) ;; *) usage ;; esac; done
  for arm in $arms; do case $arm in none | files | skill | line) ;; *) usage ;; esac; done
  logs=$(mktemp -d)
  mkdir "$logs/no-skill"
  cp -R "$root/.claude-plugin" "$root/hooks" "$root/skills" "$root/rules.md" "$logs/no-skill/"
  rm -r "$logs/no-skill/skills/architecture"
  for i in $(seq "$runs"); do
    for arm in $arms; do
      for task in $tasks; do
        run "$arm" "$task" "$logs/$task-$arm-$i.jsonl" &
      done
    done
    case " $tasks " in *" call "*)
      search haiku "$logs/search-haiku-$i.json" &
      search sonnet "$logs/search-sonnet-$i.json" &
      ;;
    esac
  done
  wait
  # A session that ends in an error, as at a rate limit, writes nothing and
  # counts as a run without each thing counted: name it. At the usage limit a
  # session can write a later result with no error and no turn: any error
  # names it.
  for log in "$logs"/*.jsonl "$logs"/*.json; do
    [ -e "$log" ] || continue
    jq -enR '[inputs | fromjson? | select(.type == "result") | .is_error] | length > 0 and all(not)' "$log" >/dev/null ||
      echo "no successful end: $log"
  done
fi

# each <counter> <argument>...: the counter, when its last argument, a glob of
# logs, found one: a run of fewer tasks or arms has no logs of the others.
each() {
  if [ -e "${!#}" ]; then "$@"; fi
}

for arm in $arms; do
  each wrapper "call $arm" "$logs"/call-"$arm"-*.jsonl
  each before "block in call $arm" Block "$logs"/call-"$arm"-*.jsonl
  each adr "store $arm" "$logs"/store-"$arm"-*.jsonl
  each split "split $arm" "$logs"/split-"$arm"-*.jsonl
  each own "own file in split $arm" "$logs"/split-"$arm"-*.jsonl
  case $arm in
    skill | line) each before "skill in $arm" craft:architecture "$logs"/*-"$arm"-*.jsonl ;;
  esac
done
each found haiku "$logs"/search-haiku-*.json
each found sonnet "$logs"/search-sonnet-*.json
echo "logs: $logs"
