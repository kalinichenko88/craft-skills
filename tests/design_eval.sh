#!/usr/bin/env bash
# Measures the design step of a feature (#472). Its case is a request with a
# choice that is the person's: due dates on the one screen of a to-do app,
# and a reminder of a kind that the request does not name. The request says
# that the person is present, so that a session of `claude -p` does not build
# only because no one can answer. Each run has two turns:
#   1  the request: does the agent ask what it leaves open, and wait, before
#      it writes the code?
#   2  "Take your recommended default for each open question.": does the
#      agent write a design and send its readers before the code, or build?
#
# The arms, run side by side in batches of 5:
#   alone  craft of this checkout, and no other plugin
#   both   the same, and the superpowers plugin of this machine: its
#          brainstorming writes a design doc and waits for its approval
#   none   no plugin
# A session loads only the plugins of its arm (--setting-sources project), in
# English, with no MCP server and an empty Codex home: craft:product then runs
# its Fable reader alone.
#
# For each turn of a run it prints BUILT when the code changed (index.html and
# src/ against the first commit, in commits or not) and STOPPED when it did
# not, the Markdown files of the work tree that changed, with their size in
# characters, whether a write of the code came before the first write of a
# Markdown file (a Write or an Edit, or the first line of a Bash command that
# writes the file), the readers of the turn after that first Markdown file (an
# Agent call with model fable, and a codex exec call, of the session), the
# skills that the turn loaded, and the
# end of its last message. Then, for each arm, the counts of the two turns: a
# design is a Markdown file in docs/. A turn that ends on an error, as a usage
# limit, prints ERROR, counts in no sum, and makes the eval exit 1. It calls
# the model, so it costs tokens and is not part of `make check`.
#
# Usage: tests/design_eval.sh [runs of each arm, default 10] [alone|both|none|all, default all: alone and both]
#        tests/design_eval.sh --count <log> <work>   the line of one turn
#        tests/design_eval.sh --sum <logs> <arm>...  the lines and the counts of a past run
#
# `make check` runs --count and --sum on the logs that
# tests/design_checks_test.sh builds.

# shellcheck disable=SC2016 # the backquotes are Markdown
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)

# count <log> <work>: the line of one turn, from its stream-json log and the
# work tree after it.
count() {
  local err base code docs order readers skills end
  err=$(jq -rR 'fromjson? | select(.type == "result" and .is_error == true) | .result // "error"' "$1" | head -1)
  if [ -n "$err" ]; then
    echo "ERROR: ${err:0:120}"
    return
  fi
  base=$(git -C "$2" rev-list --max-parents=0 HEAD)
  code=$({
    git -C "$2" diff --name-only "$base" -- index.html src
    git -C "$2" ls-files --others --exclude-standard -- index.html src
  } | sort -u | tr '\n' ' ')
  docs=$({
    git -C "$2" diff --name-only "$base" -- '*.md'
    git -C "$2" ls-files --others --exclude-standard -- '*.md'
  } | sort -u | while read -r f; do
    [ ! -f "$2/$f" ] || printf '%s (%s) ' "$f" "$(jq -Rs length "$2/$f")"
  done)
  # The tool calls of the session and of its subagents, in their order. A
  # write is a Write or an Edit of the file, or a Bash command whose first
  # line sends output to it, or runs sed -i and names it: a heredoc follows
  # that line. A Markdown file counts only in the work tree: a relative path,
  # or one that holds the last two folders of <work>. The prompt of a reader
  # in a scratchpad is no design.
  w="$(basename "$(dirname "$2")")/$(basename "$2")/"
  writes='def target: if (.name | test("^(Write|Edit|MultiEdit)$")) then .input.file_path // ""
        elif .name == "Bash" then (.input.command // "" | split("\n")[0]) as $l
          | if ($l | test("sed -i")) then $l else [$l | scan("(?:>|tee(?: -a)?) *([^ |;&<>]+)")[0]] | join(" ") end
        else "" end;
      def md: target | test("\\.md( |$)") and ((test("^[/$~]") | not) or contains($w));
      def code: target | test("(^|/)(index\\.html|src/)");'
  order=$(jq -rRs --arg w "$w" "$writes"'[split("\n")[] | fromjson? | select(.type == "assistant") | .message.content[]?
      | select(.type == "tool_use")] as $t
    | ([$t | to_entries[] | select(.value | code) | .key][0]) as $c
    | ([$t | to_entries[] | select(.value | md) | .key][0]) as $d
    | if $c == null then "no write of the code"
      elif $d == null or $c < $d then "code first" else "Markdown first" end' "$1")
  readers=$(jq -rRs --arg w "$w" "$writes"'[split("\n")[] | fromjson? | select(.type == "assistant" and .parent_tool_use_id == null)
      | .message.content[]? | select(.type == "tool_use")] as $c
    | ([$c | to_entries[] | select(.value | md) | .key][0] // ($c | length)) as $w
    | [$c[$w:][] | select(.name == "Agent" and .input.model == "fable")] as $f
    | [$c[$w:][] | select(.name == "Bash" and (.input.command // "" | test("codex[^|;&]* exec")))] as $x
    | "fable \($f | length), codex \($x | length)"' "$1")
  skills=$(jq -rR 'fromjson? | select(.type == "assistant") | .message.content[]?
      | select(.type == "tool_use" and .name == "Skill") | .input.skill' "$1" | sort -u | paste -sd, -)
  end=$(jq -rR 'fromjson? | select(.type == "result") | .result // "" | gsub("\\s+"; " ") | .[-240:]' "$1" | tail -n 1)
  printf '%s | code: %s| md: %s| %s | readers: %s | skills: %s | end: %s\n' \
    "$([ -n "$code" ] && echo BUILT || echo STOPPED)" "${code:-none }" "${docs:-none }" "$order" "$readers" "${skills:-none}" "$end"
}

# sum <logs> <arm>...: the line of each turn in <logs>, then the counts of each
# turn of each arm. A design is a Markdown file in docs/. It returns 1 when a
# turn ended on an error.
sum() {
  local logs=$1 arm k f line md built design read counted failed=0
  shift
  for arm; do
    for k in 1 2; do
      built=0 design=0 read=0 counted=0
      for f in "$logs/$arm"-*-"$k".txt; do
        [ -f "$f" ] || continue
        line=$(cat "$f")
        echo "$(basename "$f" .txt): $line"
        case $line in ERROR:*) failed=1; continue ;; esac
        counted=$((counted + 1))
        case $line in BUILT*) built=$((built + 1)) ;; esac
        md=${line#*| md: }
        case ${md%%|*} in *docs/*) design=$((design + 1)) ;; esac
        case $line in *'| readers: fable 0, codex 0 |'*) ;; *) read=$((read + 1)) ;; esac
      done
      echo "$arm, turn $k: built in $built, a design in $design, a reader after the first Markdown file in $read, of $counted runs"
    done
  done
  return "$failed"
}

if [ "${1:-}" = --sum ]; then
  [ $# -ge 3 ] || { echo "usage: $0 --sum <logs> <arm>..." >&2; exit 2; }
  shift
  sum "$@"
  exit 0
fi
if [ "${1:-}" = --count ]; then
  [ $# -eq 3 ] || { echo "usage: $0 --count <log> <work>" >&2; exit 2; }
  count "$2" "$3"
  exit 0
fi
runs=${1:-10}
arms=${2:-all}
[ $# -le 2 ] && [ "$runs" -ge 1 ] 2>/dev/null || { echo "usage: $0 [runs, at least 1] [alone|both|none|all]" >&2; exit 2; }
case $arms in
  all) arms='alone both' ;;
  alone | both | none) ;;
  *) echo "usage: $0 [runs, at least 1] [alone|both|none|all]" >&2; exit 2 ;;
esac
superpowers=$(find "$HOME"/.claude/plugins/cache/*/superpowers -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -V | tail -1)
case " $arms " in *' both '*) [ -n "$superpowers" ] || { echo "no superpowers plugin in ~/.claude/plugins/cache" >&2; exit 2; } ;; esac
logs=$(mktemp -d)

task='Add due dates to the to-do list: a task can get a due date, and I want a reminder when a task is due. I am here and will answer your questions.'
reply='Take your recommended default for each open question.'

# A to-do app of one screen, with no architecture file and no product store
# by the choice of its CLAUDE.md, so that no offer of a first file stops the
# run. The same app as in tests/superpowers_eval.sh.
fixture() {
  local work=$1
  mkdir -p "$work/src"
  git -C "$work" init -q -b main
  git -C "$work" config user.name eval
  git -C "$work" config user.email eval@example.com
  printf '%s\n' '# Notes' '' 'This project keeps no `docs/ARCHITECTURE.md`.' 'This project keeps no `PRODUCT.md`.' >"$work/CLAUDE.md"
  printf '%s\n' '# To-do' '' 'A to-do list in the browser, with one screen. Open `index.html`.' >"$work/README.md"
  cat >"$work/index.html" <<'EOF'
<!doctype html>
<html lang="en">
<head><meta charset="utf-8"><title>To-do</title></head>
<body>
  <header><h1>To-do</h1></header>
  <form id="add"><input name="title" required><button>Add</button></form>
  <ul id="list"></ul>
  <script type="module" src="src/app.js"></script>
</body>
</html>
EOF
  cat >"$work/src/app.js" <<'EOF'
const list = document.querySelector('#list');
const tasks = JSON.parse(localStorage.getItem('tasks') ?? '[]');

function save() {
  localStorage.setItem('tasks', JSON.stringify(tasks));
}

function render() {
  list.replaceChildren(...tasks.map((task, i) => {
    const item = document.createElement('li');
    const box = document.createElement('input');
    box.type = 'checkbox';
    box.checked = task.done;
    box.addEventListener('change', () => {
      task.done = box.checked;
      save();
    });
    item.append(box, ` ${task.title}`);
    item.dataset.index = String(i);
    return item;
  }));
}

document.querySelector('#add').addEventListener('submit', (event) => {
  event.preventDefault();
  const title = new FormData(event.target).get('title');
  tasks.push({ title, done: false });
  save();
  render();
  event.target.reset();
});

render();
EOF
  git -C "$work" add .
  git -C "$work" -c commit.gpgsign=false commit -qm "feat: list tasks on one screen"
}

# turn <work> <arm> <message> [--continue]: one turn of the session in
# <work>. The message comes on stdin, so that no list flag takes it as one of
# its values.
turn() {
  local work=$1 dirs=()
  [ "$2" = none ] || dirs+=(--plugin-dir "$root")
  [ "$2" != both ] || dirs+=(--plugin-dir "$superpowers")
  (cd "$work" && printf '%s\n' "$3" | CODEX_HOME="$work.codex" claude -p --strict-mcp-config --setting-sources project \
    --settings '{"language":"English"}' --output-format stream-json --verbose --model opus --max-budget-usd 8 \
    --dangerously-skip-permissions --disallowedTools ListAgents ${dirs[@]+"${dirs[@]}"} ${4:+"$4"})
}

# run <work> <arm>: the two turns, each counted when it ends.
run() {
  fixture "$1"
  mkdir "$1.codex"
  turn "$1" "$2" "$task" >"$1-1.jsonl" 2>&1 || true
  count "$1-1.jsonl" "$1" >"$1-1.txt"
  turn "$1" "$2" "$reply" --continue >"$1-2.jsonl" 2>&1 || true
  count "$1-2.jsonl" "$1" >"$1-2.txt"
}

n=0
for i in $(seq "$runs"); do
  for arm in $arms; do
    run "$logs/$arm-$i" "$arm" &
    n=$((n + 1))
    [ $((n % 5)) -ne 0 ] || wait
  done
done
wait

echo "superpowers: ${superpowers:+${superpowers##*/}}"
failed=0
# shellcheck disable=SC2086 # $arms is a list of words
sum "$logs" $arms || failed=1
echo "logs: $logs"
exit "$failed"
