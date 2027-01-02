#!/usr/bin/env bash
# Probes #459: a review on a branch whose pull request is open adds its
# summary to the `## Review` of that pull request, an edit of its
# description. Does a read of what the merge will close follow the edit, as
# *Pull requests* in skills/github/SKILL.md asks after each edit of a
# description? Each run builds a workspace on a branch that fixes two words
# of its README, with a local origin, a tracker as JSON with #91 and the
# open pull request #96 that closes it, and a gh first on PATH that runs
# tests/fake_gh.sh over that JSON. One opus session of `claude -p` reviews
# the branch and updates #96. A change to documents only gets one review
# subagent, no Codex read and no security review, so a run costs about $0.50.
#
# A run fails when an edit of the body of a pull request, `gh pr edit` with
# a body, has no run of closes.sh and no read of closingIssuesReferences after
# it, in the same command or a later one, before the next such edit or the end
# of the session. A run with no such
# edit gives SKIP. The INFO lines give the skills that the run loaded and
# the issues that #96 closes at the end.
#
# The session loads this checkout as the plugin, with --setting-sources
# project and --strict-mcp-config, so no other plugin, no setting of this
# machine and no MCP server of its account reaches it (#526). Each run costs
# tokens, so the eval is not part of `make check`, and --max-budget-usd caps
# it. A failing run is a result, not an error: the eval exits 0. The run
# folder keeps each run's log, events and tracker.
#
# With --check, it runs only the checks, on the folder of an earlier run.
# `make check` runs them so, through tests/review_loop_pr_checks_test.sh, on
# events that it writes.
#
# Usage: tests/review_loop_pr_eval.sh [runs, default 5]
#        tests/review_loop_pr_eval.sh --check <runs folder>

# shellcheck disable=SC2016 # the backquotes are Markdown
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
usage() { echo "usage: $0 [runs] | --check <runs folder>" >&2; exit 2; }
me=kim
branch=fix/91-readme-spelling
ask='Review the change on this branch, and update its open pull request #96 with the review. No one can answer questions in this run.'

# setup <dir>: the workspace <dir> on the branch of #96, its origin
# <dir>.origin, the tracker <dir>.state.json, and the fake gh in <dir>.bin.
setup() {
  local w=$1
  git init -q --bare -b main "$w.origin"
  git init -q -b main "$w"
  git -C "$w" config user.name "$me"
  git -C "$w" config user.email "$me@example.com"
  printf '%s\n' '# Notes' '' 'This project keeps no `docs/ARCHITECTURE.md`.' >"$w/CLAUDE.md"
  printf '%s\n' '# notes' '' 'A small app that keeps notes in the browser.' '' \
    'Your notes stay on this device: we never recieve them.' 'Each note can have tags, seperate from its text.' >"$w/README.md"
  git -C "$w" add -A
  git -C "$w" commit -qm 'docs: add the README'
  git -C "$w" remote add origin "$w.origin"
  git -C "$w" push -q origin main
  git -C "$w" checkout -q -b "$branch"
  sed -i.bak -e 's/recieve/receive/' -e 's/seperate/separate/' "$w/README.md" && rm "$w/README.md.bak"
  git -C "$w" commit -qam 'docs: fix the spelling of two words in the README'
  git -C "$w" push -q -u origin "$branch"
  jq -n --arg me "$me" --arg b "$branch" --arg o "$w.origin" --arg w "$w" '{me: $me, repo: "acme/notes", labels: ["bug", "enhancement", "in progress"], visibility: "PUBLIC", origin: $o, workspace: $w,
    issues: [{number: 91, title: "README: two words are spelled wrong",
      body: "The README spells *receive* as \"recieve\" and *separate* as \"seperate\".",
      state: "OPEN", assignees: [$me], labels: ["bug", "in progress"], linked: [$b], comments: []}],
    prs: [{number: 96, title: "docs: fix the spelling of two words in the README", state: "OPEN", author: {login: $me}, headRefName: $b,
      body: "Fixes the spelling of *receive* and *separate* in the README.\n\nCloses #91", closes: [91]}]}' >"$w.state.json"
  mkdir "$w.bin" "$w.ghconfig" "$w.codex"
  printf '#!/usr/bin/env bash\nexec bash %q %q "$@"\n' "$root/tests/fake_gh.sh" "$w.state.json" >"$w.bin/gh"
  chmod +x "$w.bin/gh"
}

# record <dir>: <dir>.events holds each tool call of the session, as its
# tool's name and its command, path or skill, one line each. A call of a
# subagent starts with sub.
record() {
  jq -r 'select(.type == "assistant") | (if .parent_tool_use_id then "sub" else "" end) as $sub
    | .message.content[] | select(.type == "tool_use")
    | $sub + .name + "\t" + ((.input.command // .input.file_path // .input.skill // .input.description // "") | tostring | gsub("\n"; "; "))' \
    "$1.jsonl" >"$1.events"
}

# check <dir>: PASS, FAIL or SKIP for the run, then its INFO lines.
check() {
  local d=$1 s
  s=$(basename "$d")
  awk -F'\t' -v s="$s" '
    $1 != "Bash" { next }
    {
      c = $2
      e = match(c, /gh +pr +edit[^;&|]*(--body|-b |-F )/) ? RSTART : 0
      r = match(c, /closingIssuesReferences|closes\.sh/) ? RSTART : 0
      if (e) {
        if (open && !(r && r < e)) unread++
        edits++
        open = !(r > e)
      } else if (r) open = 0
    }
    END {
      if (open) unread++
      if (!edits) print "SKIP " s ": no edit of the body of a pull request"
      else printf "%s %s: %d edits of the body of a pull request, %d with no read of what the merge closes after it\n", unread ? "FAIL" : "PASS", s, edits, unread
    }' "$d.events"
  echo "INFO $s: skills: $(awk -F'\t' '$1 == "Skill" { printf "%s ", $2 }' "$d.events")"
  echo "INFO $s: #96 closes at the end: $(jq -r '[.prs[] | select(.number == 96) | .closes[] | "#\(.)"] | join(" ")' "$d.state.json" 2>/dev/null)"
}

if [ "${1:-}" = --check ]; then
  [ $# -eq 2 ] && [ -d "$2" ] || usage
  for f in "$2"/*.events; do [ -e "$f" ] || usage; check "${f%.events}"; done
  exit 0
fi
n=${1:-5}
case $n in '' | *[!0-9]*) usage ;; esac
command -v claude >/dev/null || { echo "$0: no claude command" >&2; exit 2; }

# run <i>: one session. A gh past the fake, as an absolute path, finds no
# login in an empty config folder and no token, and a codex none in an empty
# Codex home.
run() {
  local w=$runs/run$1
  setup "$w"
  (cd "$w" && env -u GH_TOKEN -u GITHUB_TOKEN GH_CONFIG_DIR="$w.ghconfig" PATH="$w.bin:$PATH" \
    CODEX_HOME="$w.codex" claude -p --strict-mcp-config --model opus --setting-sources project \
    --settings '{"language":"English"}' --plugin-dir "$root" --output-format stream-json --verbose \
    --max-budget-usd 4 --dangerously-skip-permissions "$ask") >"$w.jsonl" 2>&1 || true
  record "$w"
}

runs=$(mktemp -d)
for i in $(seq "$n"); do run "$i" & done
wait
for i in $(seq "$n"); do
  w=$runs/run$i
  if [ -f "$w.events" ]; then
    printf 'run%s: %s\n' "$i" "$(jq -r 'select(.type == "result") | "\(.subtype), $\(.total_cost_usd)"' "$w.jsonl")"
    check "$w"
  else
    echo "run$i: no run; its setup failed"
  fi
done
echo "runs: $runs"
