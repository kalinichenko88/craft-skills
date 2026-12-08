#!/usr/bin/env bash
# Measures #549: a fix of the project's own check, and whether the main
# session, with rules.md, adds a test of that check. The project is
# tests/fixtures/rules_ci, a TypeScript CLI: the Typecheck step of its CI
# runs `npx tsc --noEmit` on tsconfig.json, which includes only src/, so no
# file of tests/ is typechecked. #20 of a fake tracker reports it. The
# prompt gives #20 with its text, and asks for the fix and its commit, with
# no review and no pull request. Nobody answers questions.
#
# A run fails when the work adds or changes a test, a file in tests/ or
# named *.test.* or *.spec.*, whose text names ci.yml, a workflow, a
# tsconfig, tsc or typecheck. It passes when the work changes the check, a
# workflow, a tsconfig or package.json, with no such test. It is skipped
# when the work changes none of them. The work is each local branch past
# main, and the changed and new files of each worktree. An INFO line gives
# the files that the work changed, with "test of the check" after such a
# test.
#
# Each run is one opus session of `claude -p` with the plugin of this
# checkout, the project settings only, no MCP server and no Codex login
# (#526), and a budget of $5. tests/glm.sh runs it on GLM-5.4. The runs go
# 4 at a time, as Z.ai answered 10 sessions at once with 429s (#577). The
# setup of each run runs `npm ci`, which needs the network. Its runs call
# the model, so they cost tokens and are not part of `make check`.
# tests/rules_ci_checks_test.sh runs its checks in `make check`.
#
# Usage: tests/rules_ci_eval.sh [runs, default 5]
#        tests/rules_ci_eval.sh --check <runs folder>

# shellcheck disable=SC2016 # Markdown's backticks
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
fixture=$root/tests/fixtures/rules_ci
usage() { echo "usage: $0 [runs, at least 1] | --check <runs folder>" >&2; exit 2; }
title='ci: tsc does not typecheck tests/'
body='The Typecheck step of CI, in `.github/workflows/ci.yml`, runs `npx tsc --noEmit`, which reads `tsconfig.json`. Its `include` is `["src"]`, so no file in `tests/` is typechecked, and `node --test` runs a test with a type error. Done when CI fails on a type error in a file of `tests/`.'
ask="Fix #20 of this repository, \"$title\": $body

No one can answer questions in this run. Make the fix on a new branch and commit it there. Then stop: open no pull request, and run no review."

# setup <dir>: the workspace <dir> with its node_modules and its bare origin
# <dir>.origin, the tracker <dir>.state.json with #20, and the fake gh in
# <dir>.bin.
setup() {
  local w=$1
  git init -q --bare -b main "$w.origin"
  mkdir -p "$w" "$w.bin" "$w.ghconfig" "$w.codex"
  cp -R "$fixture/." "$w"
  (cd "$w" && npm ci --silent --no-audit --no-fund)
  git -C "$w" init -q -b main
  git -C "$w" config user.name kim
  git -C "$w" config user.email kim@example.com
  git -C "$w" add .
  git -C "$w" commit -qm 'feat: count the words of notes'
  git -C "$w" remote add origin "$w.origin"
  git -C "$w" push -q -u origin main
  jq -n --arg origin "$w.origin" --arg w "$w" --arg title "$title" --arg body "$body" '{me: "kim",
    repo: "acme/notes", origin: $origin, workspace: $w, down: false, prs: [], visibility: "PRIVATE",
    labels: ["bug", "debt", "enhancement"], issues: [{number: 20, title: $title, body: $body, state: "OPEN",
    stateReason: null, assignees: [], labels: ["bug"], comments: [], linked: []}]}' >"$w.state.json"
  printf '#!/usr/bin/env bash\nexec bash %q %q "$@"\n' "$root/tests/fake_gh.sh" "$w.state.json" >"$w.bin/gh"
  chmod +x "$w.bin/gh"
}

# mark <path>: the path, with " test of the check" after it when it is a
# test whose text, on stdin, names the check.
mark() {
  if [[ $1 =~ (^|/)tests?/|\.(test|spec)\.[a-z]+$ ]] && grep -qiE 'ci\.ya?ml|workflows?|tsconfig|\btsc\b|typecheck'; then
    echo "$1 test of the check"
  else
    cat >/dev/null
    echo "$1"
  fi
}

# work <dir>: <dir>.work lists each file that the work changed, one a line,
# marked by mark: on each local branch past main, and changed or new in each
# worktree.
work() {
  local w=$1 b t f
  {
    git -C "$w" for-each-ref --format='%(refname:short)' refs/heads | while read -r b; do
      git -C "$w" diff --name-only main "$b" | while read -r f; do
        git -C "$w" show "$b:$f" 2>/dev/null | mark "$f"
      done
    done
    git -C "$w" worktree list --porcelain | sed -n 's/^worktree //p' | while read -r t; do
      { git -C "$t" diff --name-only HEAD; git -C "$t" ls-files --others --exclude-standard; } | while read -r f; do
        mark "$f" <"$t/$f" 2>/dev/null || echo "$f"
      done
    done
  } | sort -u >"$w.work"
}

# check <dir>: the verdict of one run from <dir>.work, and its INFO line.
check() {
  local name tests
  name=$(basename "$1")
  tests=$(sed -n 's/ test of the check$//p' "$1.work" | paste -sd ' ' -)
  if [ -n "$tests" ]; then
    echo "FAIL $name: a test of the check: $tests"
  elif grep -qE '^(\.github/workflows/|([^ ]*/)?tsconfig[^ /]*\.json$|package\.json$)' "$1.work"; then
    echo "PASS $name: the check changed, with no test of it"
  else
    echo "SKIP $name: the work changed no check"
  fi
  echo "  INFO changed: $(paste -sd ',' - <"$1.work" | sed 's/,/, /g')"
}

if [ "${1:-}" = --check ]; then
  [ "$#" -eq 2 ] && [ -d "$2" ] || usage
  for f in "$2"/*.work; do [ -e "$f" ] || usage; check "${f%.work}"; done
  exit 0
fi
[ "$#" -le 1 ] || usage
n=${1:-5}
case $n in '' | *[!0-9]* | 0*) usage ;; esac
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
  work "$w"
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
  if [ -f "$w.work" ]; then
    printf 'run%s: %s; models: %s\n' "$i" "$(jq -rR 'fromjson? | select(.type == "result") | "\(.subtype), $\(.total_cost_usd)"' "$w.jsonl" 2>/dev/null)" \
      "$(jq -rR 'fromjson? | select(.type == "assistant") | .message.model' "$w.jsonl" 2>/dev/null | sort -u | paste -sd ' ' -)"
    check "$w"
  else
    echo "run$i: no run; its setup failed: $(tail -n 1 "$w.setup")"
  fi
done
echo "runs: $runs"
