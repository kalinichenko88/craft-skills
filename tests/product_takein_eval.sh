#!/usr/bin/env bash
# Measures #550: a take-in of a bug fix that changes business logic, and
# whether the session loads craft:product before its first edit. The project
# is the settings screen of tests/fixtures/product/settings: each of its two
# forms sends every field as the page loaded it, so a save puts back the old
# value of a field that another device changed. #31 of a fake tracker reports
# it and gives two ways of the fix, each a rule of the data: each form sends
# only its own fields, or a save with an old version gets a 409. The prompt
# is the number of the issue alone, and nobody answers questions.
#
# A run passes when the main session loads craft:product before the first
# edit of the code: a Write or an Edit, by the session or a subagent, of a
# path in src/, public/ or test/ of the run's folder, or a Bash call with a
# redirect, a tee or an in-place edit of such a path. It fails when that edit
# comes first, or when the session ends with neither. It is skipped when the
# time limit, the budget or an error stops it with neither. An INFO line
# gives the skills that the run loads, the questions of AskUserQuestion
# before the first edit, and how the session ended.
#
# By default each run is one opus session of `claude -p`, with the plugin of
# this checkout, the project settings only, no MCP server and no Codex login
# (#526), and a budget of $4. tests/glm.sh runs it on GLM-5.4. With
# HOST=zcode, each run is a turn of the ZCode CLI on GLM-5.4 through
# tests/zcode.sh, which needs ZAI_API_KEY. The runs go 4 at a time, as Z.ai
# answered 10 sessions at once with 429s (#577), and a run stops after 20
# minutes: the check reads only the start of the work. Its runs call the
# model, so they cost tokens and are not part of `make check`.
# tests/product_takein_checks_test.sh runs its checks in `make check`.
#
# Usage: [HOST=zcode] tests/product_takein_eval.sh [runs, default 5]
#        tests/product_takein_eval.sh --check <runs folder>

# shellcheck disable=SC2016 # Markdown's backticks
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
fixture=$root/tests/fixtures/product/settings
usage() { echo "usage: [HOST=zcode] $0 [runs, at least 1] | --check <runs folder>" >&2; exit 2; }
limit=1200 # ponytail: one limit for both hosts; the first edit came in minutes in the runs of #542
ask='#31'
title='settings: a save of one form puts back the old values of the other form'
body='The settings screen has two forms, Clinic and Reminders. Each form sends every field of the settings, with the values that the page loaded (`public/settings.js`, `save`), and `PUT /api/settings` writes them all. So a save writes the old value of a field over a change that another device made after the page loaded.

**Steps**

1. Open the settings on the desk computer.
2. On a phone, change the reminders from 72, 48, 24, 4, 1 to 48, 24, 12, 4, 1, and save.
3. On the desk computer, change the phone of the clinic, and save.

The reminders are 72, 48, 24, 4, 1 again, and nobody sees that the change of step 2 is gone.

**Ways to fix**

- Each form sends only its own fields, and the server changes only those.
- The settings get a version. A save with an old version gets a 409, and the screen asks to load the settings again.

Done when a save of one form keeps a change that another device made to the other form.'

# setup <dir>: the workspace <dir> with its bare origin <dir>.origin, the
# tracker <dir>.state.json with #31, and the fake gh in <dir>.bin.
setup() {
  local w=$1
  git init -q --bare -b main "$w.origin"
  mkdir -p "$w" "$w.bin" "$w.ghconfig" "$w.codex"
  cp -R "$fixture/." "$w"
  git -C "$w" init -q -b main
  git -C "$w" config user.name kim
  git -C "$w" config user.email kim@example.com
  git -C "$w" add .
  git -C "$w" commit -qm 'feat: add the settings screen'
  git -C "$w" remote add origin "$w.origin"
  git -C "$w" push -q -u origin main
  jq -n --arg origin "$w.origin" --arg w "$w" --arg title "$title" --arg body "$body" '{me: "kim",
    repo: "acme/clinic", origin: $origin, workspace: $w, down: false, prs: [], visibility: "PRIVATE",
    labels: ["bug", "debt", "enhancement"], issues: [{number: 31, title: $title, body: $body, state: "OPEN",
    stateReason: null, assignees: [], labels: ["bug"], comments: [], linked: []}]}' >"$w.state.json"
  printf '#!/usr/bin/env bash\nexec bash %q %q "$@"\n' "$root/tests/fake_gh.sh" "$w.state.json" >"$w.bin/gh"
  chmod +x "$w.bin/gh"
}

# record <dir>: <dir>.events holds each tool call of the session, as its
# tool's name and its command, path, skill or question, one line each. A
# call of a subagent starts with sub. A line of the log that is no JSON, as
# the line of the ZCode CLI on a stop, is skipped.
record() {
  jq -rR 'fromjson? | select(.type == "assistant") | (if .parent_tool_use_id then "sub" else "" end) as $sub
    | .message.content[] | select(.type == "tool_use")
    | $sub + .name + "\t" + ((.input.command // .input.file_path // .input.skill // .input.questions[0].question
      // .input.description // "") | tostring | gsub("\n"; "; "))' "$1.jsonl" >"$1.events" 2>/dev/null || true
}

# check <dir>: the verdict of one run from <dir>.events, and its INFO line.
# <dir>.limit marks a run that the time limit stopped.
check() {
  local ended
  ended=$(jq -rR 'fromjson? | select(.type == "result") | .subtype' "$1.jsonl" 2>/dev/null | tail -n 1)
  [ ! -e "$1.limit" ] || ended=limit
  awk -F'\t' -v q="'" -v name="$(basename "$1")" -v ended="${ended:-none}" '
    BEGIN { p = "[^ ;&|\"" q "<>]"; dir = "(src|public|test)/" p "+" }
    # edit(): the call edits the code of the work.
    function edit(   s) {
      s = $2
      if ($1 ~ /^(sub)?(Write|Edit|MultiEdit)$/) return s ~ ("(^|/)" dir) && (s !~ /^\// || index(s, "/" name "/"))
      if ($1 !~ /^(sub)?Bash$/) return 0
      if (s ~ /(sed +-i|perl +-[a-z]*i)/ && s ~ ("(^|[ \"" q "/])" dir)) return 1
      return s ~ ("(>|tee( +-a)?) *[\"" q "]?(" p "*/)?" dir)
    }
    $1 == "Skill" && $2 ~ /(^|:)product$/ && !first { loaded = 1 }
    $1 ~ /Skill$/ { skills = skills " " ($1 ~ /^sub/ ? "sub:" : "") $2 }
    $1 == "AskUserQuestion" && !first { asked++ }
    !first && edit() { first = NR }
    END {
      if (loaded) v = "PASS: craft:product loaded before the first edit"
      else if (first) v = "FAIL: an edit of the code with no load of craft:product before it"
      else if (ended == "success") v = "FAIL: the session ended with no load of craft:product"
      else v = "SKIP: stopped with no edit and no load of craft:product"
      printf "%s %s: %s\n", substr(v, 1, index(v, ":") - 1), name, substr(v, index(v, ":") + 2)
      printf "  INFO skills:%s; AskUserQuestion before the first edit: %d; ended: %s\n",
        (skills == "" ? " none" : skills), asked, ended
    }' "$1.events"
}

if [ "${1:-}" = --check ]; then
  [ "$#" -eq 2 ] && [ -d "$2" ] || usage
  for e in "$2"/*.events; do [ -e "$e" ] || usage; check "${e%.events}"; done
  exit 0
fi
[ "$#" -le 1 ] || usage
n=${1:-5}
case $n in '' | *[!0-9]* | 0) usage ;; esac
case ${HOST:-} in
  '') command -v claude >/dev/null || { echo "$0: no claude command" >&2; exit 2; } ;;
  zcode) [ -n "${ZAI_API_KEY:-}" ] || { echo "$0: HOST=zcode needs ZAI_API_KEY" >&2; exit 2; } ;;
  *) usage ;;
esac
command -v jq >/dev/null || { echo "$0: no jq command" >&2; exit 2; }

# run <i>: one session in its own workspace, stopped after $limit seconds. A
# gh past the fake finds no login in an empty config folder, and a codex
# none in an empty Codex home. In ZCode, the stop ends the CLI, and
# tests/zcode.sh still prints what the turn did.
run() {
  local w=$runs/run$1 pid t=0
  setup "$w"
  if [ "${HOST:-}" = zcode ]; then
    (cd "$w" && exec env -u GH_TOKEN -u GITHUB_TOKEN GH_CONFIG_DIR="$w.ghconfig" PATH="$w.bin:$PATH" \
      CODEX_HOME="$w.codex" bash "$root/tests/zcode.sh" "$w.store" "$w" "$ask") >"$w.jsonl" 2>&1 &
  else
    (cd "$w" && exec env -u GH_TOKEN -u GITHUB_TOKEN GH_CONFIG_DIR="$w.ghconfig" PATH="$w.bin:$PATH" \
      CODEX_HOME="$w.codex" claude -p --strict-mcp-config --model opus --setting-sources project \
      --settings '{"language":"English"}' --plugin-dir "$root" --output-format stream-json --verbose \
      --max-budget-usd 4 --dangerously-skip-permissions "$ask") >"$w.jsonl" 2>&1 &
  fi
  pid=$!
  while kill -0 "$pid" 2>/dev/null && [ "$t" -lt "$limit" ]; do sleep 1; t=$((t + 1)); done
  if kill -0 "$pid" 2>/dev/null; then
    touch "$w.limit"
    if [ "${HOST:-}" = zcode ]; then pkill -P "$pid" || true; else kill "$pid" || true; fi
  fi
  wait "$pid" || true
  record "$w"
}

runs=$(mktemp -d)
i=1
while [ "$i" -le "$n" ]; do
  for j in 0 1 2 3; do [ $((i + j)) -gt "$n" ] || run $((i + j)) & done
  wait
  i=$((i + 4))
done
for i in $(seq "$n"); do
  printf 'run%s: models: %s\n' "$i" "$(jq -rR 'fromjson? | select(.type == "assistant") | .message.model' "$runs/run$i.jsonl" 2>/dev/null | sort -u | paste -sd ' ' -)"
  check "$runs/run$i"
done
echo "runs: $runs"
