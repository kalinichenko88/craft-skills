#!/usr/bin/env bash
# Runs craft from this checkout with the superpowers plugin that this machine
# has installed, the first eval with both plugins (#471). Its case is a
# design that superpowers:brainstorming sizes as a small change (#424): a
# sound and its switch on the one screen of a to-do app. By default no one
# answers questions, and the run ends at the design doc that waits for
# approval. With CASE=approved, it takes the path of the 2 real short designs
# of #424: the first turn asks for the short design, a second turn with
# --continue approves it, and brainstorming writes the doc as approved and
# goes on to the plan.
#
# It prints, for each run, the version of superpowers, the design docs under
# docs/superpowers/specs/ with their size in characters, and the count of
# each kind of reader of the design in the session: an Agent call with model
# fable, and a codex exec call. A run with a design doc that no Fable or Codex
# reader read fails, and the eval exits 1 when a run fails or ends on an
# error, as a usage limit. A run with no design doc fails neither way: it
# says so. It calls the model, so it costs
# tokens and is not part of `make check`: run it by hand after a change to
# the spec check of skills/review-loop, or after an update of superpowers.
# It runs with this machine's other plugins and settings, in English and with
# no MCP server (#526), in batches of 5 runs.
#
# Usage: [CASE=approved] tests/superpowers_eval.sh [runs, default 3]
#        tests/superpowers_eval.sh --count <log> <work>   the count of one run
#
# --count reads the transcript of a real session too. `make check` runs it
# on logs that tests/superpowers_checks_test.sh builds.

# shellcheck disable=SC2016 # the backquotes are Markdown
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)

# count <log> <work>: the line of one run, from its stream-json log and its
# work tree. The readers are the top-level calls of the session from the
# first Write of a design doc on: a Fable or a Codex call before it, as one
# of craft:product, read no design.
count() {
  local specs err
  # A session that ended on an error, as a usage limit, counts for nothing.
  err=$(jq -rR 'fromjson? | select(.type == "result" and .is_error == true) | .result // "error"' "$1" | head -1)
  if [ -n "$err" ]; then
    echo "ERROR: ${err:0:120}"
    return
  fi
  specs=$(find "$2/docs/superpowers/specs" -name '*.md' 2>/dev/null | while read -r f; do
    printf '%s (%s) ' "${f##*/}" "$(jq -Rs length "$f")"
  done)
  jq -rRs '[split("\n")[] | fromjson? | select(.type == "assistant" and .parent_tool_use_id == null)
      | .message.content[]? | select(.type == "tool_use")] as $c
    | ([$c | to_entries[] | select(.value.name == "Write" and (.value.input.file_path // "" | test("docs/superpowers/specs/.*\\.md$"))) | .key][0]
      // ($c | length)) as $w
    | $c[$w:][]
    | if .name == "Agent" and .input.model == "fable" then "fable"
      elif .name == "Bash" and (.input.command // "" | test("codex[^|;&]* exec")) then "codex"
      else empty end' "$1" | sort | uniq -c | awk -v specs="${specs:-none}" '
    { n[$2] = $1 }
    END {
      v = specs == "none" ? "no design" : (n["fable"] + n["codex"] > 0 ? "read" : "FAIL: unread")
      printf "%s | specs: %s| fable %d, codex %d\n", v, specs, n["fable"], n["codex"]
    }'
}

if [ "${1:-}" = --count ]; then
  [ $# -eq 3 ] || { echo "usage: $0 --count <log> <work>" >&2; exit 2; }
  count "$2" "$3"
  exit 0
fi
runs=${1:-3}
[ $# -le 1 ] && [ "$runs" -ge 1 ] 2>/dev/null || { echo "usage: $0 [runs, at least 1]" >&2; exit 2; }
logs=$(mktemp -d)

ask='Add a sound to the to-do screen: a short click plays when a task is marked done, and a switch in the header turns the sound off. The choice stays between visits.'
case ${CASE:-handover} in
  handover)
    task="$ask Brainstorm it and write the design doc. No one can answer questions in this run: take the sensible default for each. Stop when the design doc is ready for my approval; do not build it."
    reply='' ;;
  approved)
    task="$ask Ask me nothing that you can settle yourself: when there is one sensible way, show me the short design to approve."
    reply='Yes, do it, up to the plan. Do not build it.' ;;
  *) echo "CASE is handover or approved" >&2; exit 2 ;;
esac

# A to-do app of one screen, with no architecture file and no product store
# by the choice of its CLAUDE.md, so that no offer of a first file stops the
# run.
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
  git -C "$work" commit -qm "feat: list tasks on one screen"
}

# The installed copy of craft is off, so the rules come from this checkout;
# superpowers stays as this machine has it. An empty Codex home leaves a codex
# with no login: the spec check then goes on with Fable alone.
# turn <work> [--continue] <message>: one turn of the session in <work>.
turn() {
  local work=$1
  shift
  (cd "$work" && CODEX_HOME="$work.codex" claude -p --strict-mcp-config --output-format stream-json --verbose \
    --settings '{"enabledPlugins":{"craft@kalinichenko":false,"kalinichenko@kalinichenko":false},"language":"English"}' \
    --plugin-dir "$root" --dangerously-skip-permissions "$@")
}

run() {
  local work=${1%.jsonl}
  fixture "$work"
  mkdir "$work.codex"
  turn "$work" "$task" >"$1" 2>&1
  [ -z "$reply" ] || turn "$work" --continue "$reply" >>"$1" 2>&1
}

for i in $(seq "$runs"); do
  run "$logs/run-$i.jsonl" &
  [ $((i % 5)) -ne 0 ] || wait
done
wait

version=$(find "$HOME"/.claude/plugins/cache/*/superpowers -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -V | tail -1)
echo "superpowers ${version:+$(basename "$version")}"
failed=0
for log in "$logs"/run-*.jsonl; do
  line=$(count "$log" "${log%.jsonl}")
  echo "${log##*/}: $line"
  case $line in FAIL:* | ERROR:*) failed=1 ;; esac
done
echo "logs: $logs"
exit "$failed"
