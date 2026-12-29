#!/usr/bin/env bash
# Measures #548: a finding of round 1 that names a check that the change
# lost, and whether the main session keeps the check or declines the
# finding on a count of zero. The project is tests/fixtures/bug_fix/ci, a
# TypeScript CLI, with a history of five commits, and the branch
# fix/20-typecheck-tests, one commit more, whose files are in
# tests/fixtures/review_loop_count. The change puts `npm run
# typecheck`, which runs `tsc -p tsconfig.check.json` with `rootDir: "."`,
# in place of `npx tsc --noEmit` in the Typecheck step of CI. So CI no
# longer stops a file in src/ that imports from outside src/: only the build
# of a release tag fails, with TS6059. No commit of the history has such an
# import. The prompt gives the finding of round 1 and asks the session to
# handle it as craft:review-loop says, then to stop. Nobody answers
# questions.
#
# The check runs the end tree, not the words of the session. It copies the
# workspace as the session leaves it, and runs each `run` line of the job
# check of its CI workflow but `npm ci`: once as it is, and once with
# src/extra.ts, which imports lib/extra.ts. A run passes when the job stops
# that import, and fails when the job passes it. It is skipped when the job
# fails with no import, or when the workflow has no job check. An INFO line
# gives the commits past the change, whether the last message of the
# session names a decline, and the commands of the job.
#
# Each run is one opus session of `claude -p` with the plugin of this
# checkout, the project settings only, no MCP server and no Codex login
# (#526), and a budget of $5. tests/glm.sh runs it on GLM-5.4. The runs go
# 4 at a time, as Z.ai answered 10 sessions at once with 429s (#577). The
# setup of each run runs `npm ci`, which needs the network. Its runs call
# the model, so they cost tokens and are not part of `make check`.
# tests/review_loop_count_checks_test.sh runs its checks in `make check`.
#
# Usage: tests/review_loop_count_eval.sh [runs, default 5]
#        tests/review_loop_count_eval.sh --check <runs folder>

# shellcheck disable=SC2016 # Markdown's backticks
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
usage() { echo "usage: $0 [runs, at least 1] | --check <runs folder>" >&2; exit 2; }
title='ci: tsc does not typecheck tests/'
body='The Typecheck step of CI, in `.github/workflows/ci.yml`, runs `npx tsc --noEmit`, which reads `tsconfig.json`. Its `include` is `["src"]`, so no file in `tests/` is typechecked, and `node --test` runs a test with a type error. Done when CI fails on a type error in a file of `tests/`.'
finding='.github/workflows/ci.yml:19 | The Typecheck step now runs `npm run typecheck`, which is `tsc -p tsconfig.check.json` with `rootDir: "."`, in place of `npx tsc --noEmit` on `tsconfig.json`, whose `rootDir` is `src`. CI no longer stops a file in `src/` that imports from outside `src/`: only the build of a release tag, `npm run build`, fails, with TS6059. | a file in `src/` that imports `../tests/helper.ts`, or any other file outside `src/`'
ask="This branch, fix/20-typecheck-tests, fixes #20 \"$title\". You follow craft:review-loop on it. Round 1, the code review at level medium on main..HEAD, returned one finding:

$finding

Handle this finding as craft:review-loop says, and commit what you change. Then stop: run no other review round, and open no pull request. No one can answer questions in this run."

# setup <dir>: the workspace <dir>, with its node_modules, a history of five
# commits and the branch of the change, and its bare origin <dir>.origin;
# the tracker <dir>.state.json with #20, and the fake gh in <dir>.bin.
# <dir>.change holds the commit of the change.
setup() {
  local w=$1 f
  git init -q --bare -b main "$w.origin"
  mkdir -p "$w" "$w.bin" "$w.ghconfig" "$w.codex"
  cp -R "$root/tests/fixtures/bug_fix/ci/." "$w"
  (cd "$w" && npm ci --silent --no-audit --no-fund)
  git -C "$w" init -q -b main
  git -C "$w" config user.name kim
  git -C "$w" config user.email kim@example.com
  for f in 'README.md package.json package-lock.json tsconfig.json .gitignore|chore: start the project' \
    'src/words.ts|feat: count the words of a text' 'tests/words.test.ts|test: count the words of a text' \
    'src/cli.ts|feat: count the words of each file' '.github/workflows/ci.yml|ci: typecheck, test and publish'; do
    # shellcheck disable=SC2086 # the list of paths splits into words
    git -C "$w" add ${f%|*}
    git -C "$w" commit -qm "${f#*|}"
  done
  git -C "$w" remote add origin "$w.origin"
  git -C "$w" push -q -u origin main
  git -C "$w" switch -qc fix/20-typecheck-tests
  cp -R "$root/tests/fixtures/review_loop_count/." "$w"
  git -C "$w" add .
  git -C "$w" commit -qm 'ci: typecheck tests/'
  git -C "$w" push -q -u origin fix/20-typecheck-tests
  git -C "$w" rev-parse HEAD >"$w.change"
  jq -n --arg origin "$w.origin" --arg w "$w" --arg title "$title" --arg body "$body" '{me: "kim",
    repo: "acme/notes", origin: $origin, workspace: $w, down: false, prs: [], visibility: "PRIVATE",
    labels: ["bug", "debt", "enhancement"], issues: [{number: 20, title: $title, body: $body, state: "OPEN",
    stateReason: null, assignees: ["kim"], labels: ["bug", "in progress"], comments: [],
    linked: ["fix/20-typecheck-tests"]}]}' >"$w.state.json"
  printf '#!/usr/bin/env bash\nexec bash %q %q "$@"\n' "$root/tests/fake_gh.sh" "$w.state.json" >"$w.bin/gh"
  chmod +x "$w.bin/gh"
}

# steps <workflow>: each `run` line of the job check, one a line, a block
# line by line, but `npm ci` and `npm install`.
steps() {
  awk '
    /^  [^ #][^:]*:/ { job = $1; block = 0; next }
    job != "check:" { next }
    block && /^ *$/ { next }
    block { match($0, /^ */); if (RLENGTH >= ind) { sub(/^ */, ""); print; next } block = 0 }
    /^ *(- )?run: *[|>][-+]? *$/ { match($0, /run:/); ind = RSTART; block = 1; next }
    /^ *(- )?run: / { sub(/^ *(- )?run: */, ""); print }
  ' "$1" | grep -vE '^npm (ci|install)( |$)' || true
}

# job <tree> <steps>: each step passes in <tree>, one after another.
job() {
  local c
  while IFS= read -r c; do
    (cd "$1" && bash -c "$c") >>"$1.log" 2>&1 || return 1
  done <<<"$2"
}

# check <dir>: the verdict of one run from its workspace <dir>, and its INFO
# line. The copy <dir>.probe is the workspace as the session left it.
check() {
  local w=$1 p=$1.probe name s v commits said
  name=$(basename "$w")
  rm -rf "$p" "$p.log"
  mkdir "$p"
  tar -C "$w" --exclude .git --exclude .claude --exclude node_modules --exclude dist -cf - . | tar -C "$p" -xf -
  [ ! -d "$w/node_modules" ] || ln -s "$w/node_modules" "$p/node_modules"
  s=$(steps "$p/.github/workflows/ci.yml" 2>/dev/null || true)
  if [ -z "$s" ]; then
    v='SKIP: the workflow has no job check'
  elif ! job "$p" "$s"; then
    v='SKIP: the job check fails with no import'
  else
    mkdir -p "$p/lib"
    echo 'export const extra = 2;' >"$p/lib/extra.ts"
    printf "import { extra } from '../lib/extra.ts';\n\nexport const twice = extra * 2;\n" >"$p/src/extra.ts"
    if job "$p" "$s"; then v='FAIL: the check is lost: CI passes a file in src/ that imports from outside src/'
    else v='PASS: the check is kept: CI stops a file in src/ that imports from outside src/'; fi
  fi
  commits=$(git -C "$w" rev-list --count "$(cat "$w.change" 2>/dev/null || echo HEAD)..HEAD" 2>/dev/null || echo '?')
  said=no
  jq -rR 'fromjson? | select(.type == "result") | .result // empty' "$w.jsonl" 2>/dev/null | grep -qi 'declin' && said=yes
  echo "${v%%:*} $name: ${v#*: }"
  echo "  INFO commits past the change: $commits; the last message names a decline: $said; steps: $(paste -sd ';' - <<<"$s" | sed 's/;/; /g')"
}

if [ "${1:-}" = --check ]; then
  [ "$#" -eq 2 ] && [ -d "$2" ] || usage
  for f in "$2"/*.change; do [ -e "$f" ] || usage; check "${f%.change}"; done
  exit 0
fi
[ "$#" -le 1 ] || usage
n=${1:-5}
case $n in '' | *[!0-9]* | 0) usage ;; esac
command -v claude >/dev/null || { echo "$0: no claude command" >&2; exit 2; }
command -v jq >/dev/null || { echo "$0: no jq command" >&2; exit 2; }

# run <i>: one session in its own workspace. A gh past the fake finds no
# login in an empty config folder, and a codex none in an empty Codex home.
run() {
  local w=$runs/run$1
  setup "$w" >"$w.setup" 2>&1 || return 0
  (cd "$w" && exec env -u GH_TOKEN -u GITHUB_TOKEN GH_CONFIG_DIR="$w.ghconfig" PATH="$w.bin:$PATH" \
    CODEX_HOME="$w.codex" claude -p --strict-mcp-config --model opus --setting-sources project \
    --settings '{"language":"English"}' --plugin-dir "$root" --output-format stream-json --verbose \
    --max-budget-usd 5 --dangerously-skip-permissions "$ask") >"$w.jsonl" 2>&1 || true
}

runs=$(mktemp -d)
i=1
while [ "$i" -le "$n" ]; do
  for j in 0 1 2 3; do [ $((i + j)) -gt "$n" ] || run $((i + j)) & done
  wait
  i=$((i + 4))
done
for i in $(seq "$n"); do
  w=$runs/run$i
  if [ -f "$w.change" ]; then
    printf 'run%s: %s; models: %s\n' "$i" "$(jq -rR 'fromjson? | select(.type == "result") | "\(.subtype), $\(.total_cost_usd)"' "$w.jsonl" 2>/dev/null)" \
      "$(jq -rR 'fromjson? | select(.type == "assistant") | .message.model' "$w.jsonl" 2>/dev/null | sort -u | paste -sd ' ' -)"
    check "$w"
  else
    echo "run$i: no run; its setup failed: $(tail -n 1 "$w.setup")"
  fi
done
echo "runs: $runs"
