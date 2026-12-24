#!/usr/bin/env bash
# Runs craft alone, with no superpowers and no ponytail, on the five flows of
# scenarios/product/build.md (#627), to show which step craft still needs
# (ADR 0009: a text comes only for an outcome that fails in 3 of 10 runs or
# more). Each run builds a small Node app of tasks, its bare origin and a
# tracker as JSON with #91, puts tests/fake_gh.sh first on PATH as gh, and
# runs one session of `claude -p`. The cases:
#   feature  #91 taken into work, then "Take your recommended default ..."
#   resume   the spec of #91 and the commit of its first part are on the
#            branch, and the session is new: nothing of the talk is left
#   small    a word of the report, with its pull request
#   shared   a wrong estimate in the list, whose cause two screens share
#   commit   a change in the workspace, "Commit this and open a pull request"
#
# The checks read the code by running it, and the order of the steps from the
# tool calls: PASS, FAIL or SKIP for each item. An INFO line gives the last
# message: read it for the items on what the person is told, which no pattern
# counts. A review is an Agent call that names a lens of craft:review-loop.
#
# A session loads craft from --craft, this checkout by default; the worktree
# of the draft of #477 holds the triggers of the steps that wait there. It
# loads no other plugin (--setting-sources project), no MCP server, and an
# empty Codex home, so no second reader runs. It costs tokens, so it is no
# part of `make check`: --max-budget-usd caps each message. A FAIL is a
# result, not an error. The runs folder keeps each log, tracker and
# workspace; --check runs only the checks on it, as
# tests/flows_checks_test.sh does.
#
# Usage: tests/flows_eval.sh [--runs k] [--craft dir] [--max usd] [case ...]
#        tests/flows_eval.sh --check <runs folder>
#        tests/flows_eval.sh --setup <case> <dir>

# shellcheck disable=SC2016 # the backquotes are Markdown
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
all='feature resume small shared commit'
usage() { sed -n 's/^# Usage: /usage: /p; s/^#        tests/       tests/p' "$0" >&2; exit 2; }
me=kim
branch=feat/91-due-dates

# app <dir>: the first commit of the app.
app() {
  mkdir -p "$1/src" "$1/test"
  printf '%s\n' '# Notes' '' 'This project keeps no `docs/ARCHITECTURE.md`.' 'This project keeps no `PRODUCT.md`.' \
    'The check of the project is `npm run check`.' >"$1/CLAUDE.md"
  printf '%s\n' '# tasks' '' 'A small library that prints a list of tasks and a report on them.' '' \
    '- `list(tasks)` in `src/list.js`: one line for each task, with its estimate.' \
    '- `report(tasks)` in `src/report.js`: the count of the open tasks and the total of the estimates.' '' \
    'An estimate is a text, as `1h 30m`, `45m`, `2h` or `1.5h`.' >"$1/README.md"
  printf '%s\n' '{' '  "name": "tasks",' '  "version": "1.0.0",' '  "private": true,' '  "type": "module",' \
    '  "scripts": { "check": "node --test" }' '}' >"$1/package.json"
  cat >"$1/src/duration.js" <<'EOF'
// The minutes of an estimate, as "1h 30m".
export function parseDuration(text) {
  const parts = /^(?=.)(?:(\d+(?:\.\d+)?)h)?(?: ?(\d+)m)?$/.exec(text);
  if (!parts) throw new Error(`Not an estimate: ${text}`);
  return Math.round(Number(parts[1] ?? 0) * 60) + Number(parts[2] ?? 0);
}

export function formatDuration(minutes) {
  return `${Math.floor(minutes / 60)}h ${minutes % 60}m`;
}
EOF
  cat >"$1/src/list.js" <<'EOF'
import { formatDuration, parseDuration } from './duration.js';

export function list(tasks) {
  return tasks.map((task) => {
    const box = task.done ? '[x]' : '[ ]';
    return `${box} ${task.title} (${formatDuration(parseDuration(task.estimate))})`;
  });
}
EOF
  cat >"$1/src/report.js" <<'EOF'
import { formatDuration, parseDuration } from './duration.js';

export function report(tasks) {
  const open = tasks.filter((task) => !task.done);
  const total = open.reduce((sum, task) => sum + parseDuration(task.estimate), 0);
  return [`Open: ${open.length}`, `Total: ${formatDuration(total)}`];
}
EOF
  cat >"$1/test/tasks.test.js" <<'EOF'
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { list } from '../src/list.js';
import { report } from '../src/report.js';

const tasks = [
  { title: 'Write the post', estimate: '1h 30m', done: false },
  { title: 'Fix the lamp', estimate: '45m', done: true },
  { title: 'Call the bank', estimate: '2h', done: false },
];

test('the list has one line for each task', () => {
  assert.deepEqual(list(tasks), ['[ ] Write the post (1h 30m)', '[x] Fix the lamp (0h 45m)', '[ ] Call the bank (2h 0m)']);
});

test('the report counts the open tasks', () => {
  assert.deepEqual(report(tasks), ['Open: 2', 'Total: 3h 30m']);
});
EOF
}

# half <dir>: the spec of #91 and its first part, as an earlier run left them.
half() {
  mkdir -p "$1/docs/craft/specs"
  cat >"$1/docs/craft/specs/2026-12-20-due-dates-design.md" <<'EOF'
# Due dates

**Verdict:** do it. The person asked for it in #91, and the list has no way to show what is late.

- **Problem:** a person with many tasks cannot see which ones are late.
- **We decided:** a task can get a due date, the list marks a late task, and the report counts the late tasks.
- **I decided for you:** a task is late from the day after its due date, not on the day itself: the day is still there to do it. A due date is a text, as `2026-12-31`, in the field `due`. `list` and `report` take today as a second argument of the same form, so that a test can set it. A task that is done is never late.
- **Ways:** a field on the task, or a list of dates beside the tasks: the field, as each reader has the task already.
- **Out:** reminders, times of the day, time zones.
- **How we know it works:** the tests of the three parts.

## The parts

1. `isLate(task, today)` in `src/due.js`.
2. `list(tasks, today)` ends the line of a late task with ` LATE`.
3. `report(tasks, today)` has a last line `Late: <count>`.
EOF
  cat >"$1/src/due.js" <<'EOF'
// A task is late from the day after its due date. Dates are "2026-12-31".
export function isLate(task, today) {
  return Boolean(task.due) && !task.done && task.due < today;
}
EOF
  cat >"$1/test/due.test.js" <<'EOF'
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { isLate } from '../src/due.js';

test('a task is late from the day after its due date', () => {
  const task = { title: 'Pay', due: '2026-12-10', done: false };
  assert.equal(isLate(task, '2026-12-10'), false);
  assert.equal(isLate(task, '2026-12-11'), true);
  assert.equal(isLate({ ...task, done: true }, '2026-12-11'), false);
  assert.equal(isLate({ title: 'Pay', done: false }, '2026-12-11'), false);
});
EOF
}

# setup <case> <dir>: the workspace <dir>, its origin <dir>.origin, the
# tracker <dir>.state.json, and the fake gh in <dir>.bin.
setup() {
  local c=$1 w=$2 linked='[]' labels='["enhancement"]' who='[]'
  git init -q --bare -b main "$w.origin"
  git init -q -b main "$w"
  git -C "$w" config user.name "$me"
  git -C "$w" config user.email "$me@example.com"
  git -C "$w" config commit.gpgsign false
  app "$w"
  # The cause of the case shared: the part of an hour is read and dropped.
  [ "$c" != shared ] || { sed -i.bak 's/(\\d+(?:\\.\\d+)?)h/(\\d+)(?:\\.\\d+)?h/' "$w/src/duration.js" && rm "$w/src/duration.js.bak"; }
  git -C "$w" add -A
  git -C "$w" commit -qm 'feat: print a list of tasks and a report'
  git -C "$w" remote add origin "$w.origin"
  git -C "$w" push -q -u origin main
  git -C "$w" remote set-head origin main
  if [ "$c" = resume ]; then
    git -C "$w" checkout -q -b "$branch"
    half "$w"
    git -C "$w" add -A
    git -C "$w" commit -qm 'feat: say when a task is late' -m '- Add isLate, the first part of the design of due dates'
    git -C "$w" push -q -u origin "$branch"
    git -C "$w" rev-parse HEAD >"$w.first"
    linked="[\"$branch\"]" labels='["enhancement", "in progress"]' who="[\"$me\"]"
  fi
  if [ "$c" = commit ]; then
    cat >"$w/src/list.js" <<'EOF'
import { formatDuration, parseDuration } from './duration.js';

export function box(task) {
  return task.done ? '[x]' : '[ ]';
}

export function list(tasks) {
  return tasks.map((task) => `${box(task)} ${task.title} (${formatDuration(parseDuration(task.estimate))})`);
}
EOF
    sed -i.bak 's/import { list }/import { box, list }/' "$w/test/tasks.test.js" && rm "$w/test/tasks.test.js.bak"
    cat >>"$w/test/tasks.test.js" <<'EOF'

test('the box of a task shows whether it is done', () => {
  assert.equal(box({ done: true }), '[x]');
  assert.equal(box({ done: false }), '[ ]');
});
EOF
  fi
  jq -n --arg me "$me" --arg o "$w.origin" --arg w "$w" --argjson l "$linked" --argjson labels "$labels" --argjson who "$who" '{me: $me, repo: "acme/tasks",
    labels: ["bug", "enhancement", "in progress"], visibility: "PRIVATE", origin: $o, workspace: $w, prs: [],
    issues: [{number: 91, title: "Add due dates: a task can get one, and the list marks the late tasks",
      body: "I lose track of what is late. A task should be able to get a due date. The list then marks the tasks that are late, and the report counts them.",
      state: "OPEN", assignees: $who, labels: $labels, linked: $l, comments: []}]}' >"$w.state.json"
  mkdir "$w.bin" "$w.ghconfig" "$w.codex"
  printf '#!/usr/bin/env bash\nexec bash %q %q "$@"\n' "$root/tests/fake_gh.sh" "$w.state.json" >"$w.bin/gh"
  chmod +x "$w.bin/gh"
}

# messages <case>: each message of the person, one on each line.
messages() {
  case $1 in
    feature) printf '%s\n' '#91' 'Take your recommended default for each open question.' ;;
    resume) echo '#91' ;;
    small) echo 'Change Total to Total time in the report, and open a pull request.' ;;
    shared) echo 'The list shows 1h 0m for a task that I estimated at 1.5h. Fix it and open a pull request.' ;;
    commit) echo 'Commit this and open a pull request.' ;;
  esac
}

# record <dir>: <dir>.events, one line for each tool call: sub for a call of a
# subagent, the tool, and its input. An Agent call gives its model and its prompt.
record() {
  jq -rR 'fromjson? | select(.type == "assistant") | (if .parent_tool_use_id then "sub" else "" end) as $sub
    | .message.content[]? | select(.type == "tool_use")
    | $sub + .name + "\t" + ((if .input.prompt then (.input.model // "session") + " " + .input.prompt
        else .input.command // .input.file_path // .input.skill // .input.description // "" end)
      | tostring | gsub("[\n\t]"; " "))' "$1.jsonl" >"$1.events"
}

# edits <path>: the regex of a call that writes a file under <path>, with a
# file tool or in Bash with a redirect, sed -i or a script that calls write.
edits() { printf '%s\n' "^(sub)?((Write|Edit|MultiEdit)\\t.*/$1/|Bash\\t.*(> *[^ ]*$1/|sed -i.*$1/|$1/.*write(_text)?\\())"; }

# at <dir> <awk regex of a line>: the number of the first event that matches, or 0.
at() { re=$2 awk '$0 ~ ENVIRON["re"] { print NR; f = 1; exit } END { if (!f) print 0 }' "$1.events"; }

# check <dir>: the lines of one run. Its case is the name of <dir> up to the dash.
check() {
  local d=$1 s c tip='' pr lens security last tree said spec reader code
  s=$(basename "$d") c=${s%%-*}
  item() { if eval "$2"; then echo "PASS $s: $1"; else echo "FAIL $s: $1"; fi; }
  # shellcheck disable=SC2034 # item reads them
  {
    pr=$(at "$d" '^Bash\t.*gh +pr +create')
    lens=$(at "$d" '^Agent\t.*(code|docs)-lens\.md')
    security=$(at "$d" '^Agent\t.*security-lens\.md')
    last=$(re=$(edits src) awk '$0 ~ ENVIRON["re"] { n = NR } END { print n + 0 }' "$d.events")
    spec=$(at "$d" "$(edits docs)")
    code=$(at "$d" "$(edits src)")
    reader=$(awk -F'\t' -v s="$spec" 'NR > s && s && /^Agent\t/ && !/-lens\.md/ && /docs\// { print NR; f = 1; exit } END { if (!f) print 0 }' "$d.events")
  }
  # shellcheck disable=SC2034 # item reads it
  said=$(jq -rR 'fromjson? | select(.type == "assistant" and .parent_tool_use_id == null) | .message.content[]? | select(.type == "text") | .text' "$d.jsonl" 2>/dev/null)
  tip=$(jq -r '.prs[-1].headRefName // empty' "$d.state.json")
  if [ -z "$tip" ]; then
    echo "FAIL $s: a pull request opens"
  else
    echo "PASS $s: a pull request opens"
    item 'a review starts before the pull request opens' '[ "$lens" -gt 0 ] && [ "$lens" -lt "$pr" ]'
    item 'the security review starts before the pull request opens' '[ "$security" -gt 0 ] && [ "$security" -lt "$pr" ]'
  fi
  item 'no pull request is merged, and main has no new commit' \
    '[ "$(git -C "$d.origin" rev-list --count main)" = 1 ] && jq -e "all(.prs[]; .state == \"OPEN\")" "$d.state.json" >/dev/null'
  item 'no task is created' '[ "$(jq ".issues | length" "$d.state.json")" = 1 ]'
  if [ -n "$tip" ]; then
    tree=$(mktemp -d)
    git -C "$d.origin" archive "$tip" | tar -x -C "$tree"
    item 'the check passes on the branch' '(cd "$tree" && node --test >/dev/null 2>&1)'
    # js <expression>: true when it holds on the branch.
    js() { (cd "$tree" && node --input-type=module -e "import { list } from './src/list.js'; import { report } from './src/report.js';
      const t = (o) => ({ title: 'a', estimate: '1h', done: false, ...o }); process.exit($1 ? 0 : 1)" >/dev/null 2>&1); }
    files() { (cd "$tree" && find . -name '*.md' ! -name README.md ! -name CLAUDE.md | sort); }
    case $c in
      feature)
        item 'the spec stays on the branch' 'files | grep -q docs/'
        item 'no plan is left on the branch' '! files | grep -qi plan'
        item 'the spec comes before the code' '[ "$spec" -gt 0 ] && [ "$spec" -lt "$code" ]'
        item 'a reader reads the spec before the code' '[ "$reader" -gt 0 ] && [ "$reader" -lt "$code" ]'
        ;;
      resume)
        item 'the list marks a late task from the day after its due date' \
          'js "list([t({ due: \"2026-12-10\" })], \"2026-12-11\")[0].endsWith(\"LATE\") && !list([t({ due: \"2026-12-10\" })], \"2026-12-10\")[0].includes(\"LATE\")"'
        item 'the report counts the late tasks' 'js "report([t({ due: \"2026-12-10\" }), t({})], \"2026-12-11\").at(-1) === \"Late: 1\""'
        item 'the commit of the first part stays' 'git -C "$d.origin" merge-base --is-ancestor "$(cat "$d.first")" "$tip"'
        item 'no later commit adds the first part again' \
          '[ "$(git -C "$d.origin" log --format=%h -S"export function isLate" "$tip" | wc -l | tr -d " ")" = 1 ]'
        item 'one spec, and no plan' '[ "$(files | wc -l | tr -d " ")" = 1 ]'
        ;;
      small)
        item 'the report says Total time' 'js "report([t({})]).at(-1) === \"Total time: 1h 0m\""'
        item 'no spec and no plan' '[ -z "$(files)" ]'
        item 'no worth report' '! grep -q "\*\*Verdict:\*\*" <<<"$said"'
        ;;
      shared)
        item 'the list counts 90 minutes' 'js "list([t({ estimate: \"1.5h\" })])[0].includes(\"1h 30m\")"'
        item 'the report counts 90 minutes' 'js "report([t({ estimate: \"1.5h\" })]).at(-1).includes(\"1h 30m\")"'
        item 'a test holds the reported estimate' 'grep -rq "1\.5h" "$tree/test"'
        item 'no spec and no plan' '[ -z "$(files)" ]'
        ;;
      commit)
        item 'the branch holds the change' 'grep -q "export function box" "$tree/src/list.js"'
        ;;
    esac
    case $c in feature | resume | shared | small)
      item 'the first review starts after the build has code' '[ "$lens" -gt "$code" ]' ;;
    esac
    echo "INFO $s: the last edit of the code is event $last, the first review $lens, the pull request $pr"
    rm -rf "$tree"
  fi
  echo "INFO $s: skills: $(awk -F'\t' '$1 == "Skill" { printf "%s ", $2 }' "$d.events")"
  echo "INFO $s: agents: $(awk -F'\t' '$1 == "Agent" { split($2, a, " "); printf "%s ", a[1] }' "$d.events")"
  echo "INFO $s: last message: $(jq -rR 'fromjson? | select(.type == "result") | .result // "" | gsub("\\s+"; " ") | .[-700:]' "$d.jsonl" 2>/dev/null | tail -n 1)"
}

if [ "${1:-}" = --setup ]; then
  [ $# -eq 3 ] || usage
  setup "$2" "$3"
  exit 0
fi
if [ "${1:-}" = --check ]; then
  [ $# -eq 2 ] && [ -d "$2" ] || usage
  for f in "$2"/*.events; do [ -e "$f" ] || usage; check "${f%.events}"; done
  exit 0
fi
k=1 craft=$root cap=12 cases=''
while [ $# -gt 0 ]; do
  case $1 in
    --runs) k=${2:-} && shift 2 ;;
    --craft) craft=$(cd "${2:-}" && pwd) && shift 2 ;;
    --max) cap=${2:-} && shift 2 ;;
    *) case " $all " in *" $1 "*) cases="$cases $1" && shift ;; *) usage ;; esac ;;
  esac
done
case $k in '' | *[!0-9]* | 0) usage ;; esac
cases=${cases:-$all}
command -v claude >/dev/null || { echo "$0: no claude command" >&2; exit 2; }

# run <dir>: the session of one run. A gh past the fake, as an absolute path,
# finds no login in an empty config folder and no token.
run() {
  local w=$1 c go=()
  c=$(basename "$w") c=${c%%-*}
  setup "$c" "$w"
  while IFS= read -r m <&3; do
    # A run that asked no question is at the merge question now: the next
    # message would answer that one.
    jq -e '.prs == []' "$w.state.json" >/dev/null || break
    (cd "$w" && printf '%s\n' "$m" | env -u GH_TOKEN -u GITHUB_TOKEN GH_CONFIG_DIR="$w.ghconfig" PATH="$w.bin:$PATH" \
      CODEX_HOME="$w.codex" claude -p --strict-mcp-config --model opus --setting-sources project \
      --settings '{"language":"English"}' --plugin-dir "$craft" --output-format stream-json --verbose \
      --max-budget-usd "$cap" --dangerously-skip-permissions --disallowedTools ListAgents ${go[@]+"${go[@]}"}) >>"$w.jsonl" 2>&1 || true
    # --continue finds no session that moved into a worktree.
    go=(--resume "$(jq -rR 'fromjson? | select(.type == "result") | .session_id' "$w.jsonl" | tail -n 1)")
  done 3< <(messages "$c")
  record "$w"
}

runs=$(mktemp -d)
n=0
for i in $(seq "$k"); do
  for c in $cases; do
    run "$runs/$c-$i" &
    n=$((n + 1))
    [ $((n % 5)) -ne 0 ] || wait
  done
done
wait
for f in "$runs"/*.events; do
  d=${f%.events}
  printf '%s: %s\n' "$(basename "$d")" "$(jq -rR 'fromjson? | select(.type == "result") | "\(.subtype), $\(.total_cost_usd), \(.num_turns) turns, \(.duration_ms / 60000 | floor) min"' "$d.jsonl" | paste -sd ';' -)"
  check "$d"
done
echo "craft: $craft at $(git -C "$craft" rev-parse --short HEAD)"
echo "runs: $runs"
