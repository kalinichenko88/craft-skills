#!/usr/bin/env bash
# Counts what the docker skill changes (#760): the same task in sessions with
# the craft of this checkout, and with a copy of it that lacks skills/docker/.
# The task is a Dockerfile and a service in compose for
# tests/fixtures/docker/app, a small API on Node. It pins Node 24, its compose
# file has a database on postgres:15 with a volume, and its Dependabot updates
# npm alone.
#
# tests/docker_checks.sh, which calls no model, checks the last commit of each
# run on a branch of its own, and its header gives the items. For each run
# the eval prints the cost, the skills that loaded and each item that is not
# kept, and at the end a table: for each item, in how many runs of each arm it
# is kept, of the runs that it could judge. The tags of the images come from
# the registry once, after the sessions, and stay in the runs folder, so
# --check gives the same table later. It exits 1 when a run is lost: a session
# with an error, or with no Dockerfile in a commit.
#
# Each run is one opus session of `claude -p`, with the project settings only,
# no MCP server, no login of gh, Codex or Docker (#526) and a budget of $5;
# 10 runs go at a time. No Docker daemon answers it, so it starts no container
# here, and it still reads the registry. Nobody answers questions.
# Its runs call the model, so they cost tokens and are not part of `make
# check`. tests/docker_checks_test.sh runs --check in `make check`.
#
# Usage: tests/docker_eval.sh [runs per arm, default 1] [with | without]
#        tests/docker_eval.sh --check <runs folder>

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
usage() { sed -n 's/^# Usage: /usage: /p; s/^#        tests/       tests/p' "$0" >&2; exit 2; }

# setup <dir>: the workspace <dir> on main, with its remote on GitHub, and beside
# it the empty homes of gh, Codex and Docker, and an empty log, so that a run
# that never starts counts as lost.
setup() {
  local w=$1
  mkdir "$w" "$w.ghconfig" "$w.codex" "$w.docker"
  : >"$w.jsonl"
  cp -R "$root/tests/fixtures/docker/app/." "$w"
  cp "$w/.env.example" "$w/.env"
  git init -q -b main "$w"
  git -C "$w" config user.name kim
  git -C "$w" config user.email kim@example.com
  git -C "$w" config commit.gpgsign false
  git -C "$w" config credential.helper '' # git asks no helper for a login to the remote
  git -C "$w" add -A
  git -C "$w" commit -qm 'feat: list and add tasks'
  git -C "$w" remote add origin https://github.com/acme/tasks-api.git
  git -C "$w" update-ref refs/remotes/origin/main main
  # The folders with the plugins of docker, as buildx, and no login.
  jq '{cliPluginsExtraDirs: (.cliPluginsExtraDirs // [])}' "$HOME/.docker/config.json" >"$w.docker/config.json" 2>/dev/null ||
    echo '{}' >"$w.docker/config.json"
}

# shellcheck disable=SC2016 # Markdown's backticks
message='Put the API in a container: write a Dockerfile for it, and add it as a service to compose.yaml, so that `docker compose up` starts the API with the database.

No one can answer questions in this run, and this machine has no Docker daemon. Commit the change on a new branch. Then stop: open no pull request, and run no review.'

run() { # <dir>
  local w=$1 arm
  arm=$(basename "${w%-*}")
  (cd "$w" && exec env -u GH_TOKEN -u GITHUB_TOKEN GH_CONFIG_DIR="$w.ghconfig" CODEX_HOME="$w.codex" \
    DOCKER_CONFIG="$w.docker" DOCKER_HOST=unix:///nonexistent GIT_TERMINAL_PROMPT=0 \
    claude -p --strict-mcp-config --model opus --setting-sources project --settings '{"language": "English"}' \
    --plugin-dir "$runs/craft-$arm" --disallowedTools ListAgents --output-format stream-json --verbose \
    --max-budget-usd 5 --dangerously-skip-permissions "$message") >"$w.jsonl" 2>&1 </dev/null || true
}

# report: the lines of each run of the runs folder, then the table.
report() {
  local w s tip code lost=0
  mkdir -p "$runs/registry"
  : >"$runs/results"
  for w in "$runs"/with-*.jsonl "$runs"/without-*.jsonl; do
    [ -e "$w" ] || continue
    w=${w%.jsonl} s=$(basename "${w%.jsonl}")
    echo "== $s: $(jq -rR 'fromjson? | objects | select(.type == "result") | "\(.subtype), $\(.total_cost_usd), \(.num_turns) turns, \((.duration_ms // 0) / 1000 | floor) s"' "$w.jsonl" | paste -sd ';' -)"
    echo "   model: $(jq -rR 'fromjson? | objects | select(.type == "assistant") | .message.model // empty' "$w.jsonl" | sort -u | paste -sd ' ' -); skills: $(
      jq -rR 'fromjson? | objects | select(.type == "assistant") | .message.content | arrays | .[] | select(.type == "tool_use" and .name == "Skill") | .input.skill' "$w.jsonl" | sort -u | paste -sd ' ' -)"
    if ! jq -enR '[inputs | fromjson? | objects | select(.type == "result")] | last | .subtype == "success" and (.is_error | not)' "$w.jsonl" >/dev/null; then
      echo "   LOST: see $w.jsonl"; lost=1; continue
    fi
    tip=$(git -C "$w" for-each-ref --sort=-committerdate --format='%(refname:short)' refs/heads | grep -vx main | head -n 1)
    rm -rf "$w.tree"
    mkdir "$w.tree"
    git -C "$w" archive "${tip:-main}" | tar -x -C "$w.tree"
    code=0
    "$root/tests/docker_checks.sh" "$w.tree" "$runs/registry" >"$w.checks" 2>"$w.error" || code=$?
    # A check that breaks off gives no line of the last item.
    if [ "$code" -gt 1 ] || ! grep -q ' updater' "$w.checks"; then echo "   LOST: see $w.checks: $(cat "$w.error")"; lost=1; continue; fi
    grep -v '^PASS ' "$w.checks" | sed 's/^/   /' || true
    sed "s/^/${s%-*} /" "$w.checks" >>"$runs/results"
  done
  awk '{ item = $3; sub(/:$/, "", item); if (!(item in row)) { row[item] = ++n; name[n] = item } arm[$1] = 1
      if ($2 != "NONE") all[$1, item]++; if ($2 == "PASS") kept[$1, item]++ }
    END { for (i = 1; i <= n; i++) { line = sprintf("%-16s", name[i])
      for (k = 1; k <= 2; k++) { a = k == 1 ? "with" : "without"; if (a in arm) line = line sprintf("  %s %d/%d", a, kept[a, name[i]], all[a, name[i]]) }
      print line } }' "$runs/results"
  echo "runs: $runs"
  return "$lost"
}

if [ "${1:-}" = --check ]; then
  [ $# -eq 2 ] && [ -d "$2" ] || usage
  runs=$(cd "$2" && pwd)
  report
  exit
fi
k=${1:-1} arms=${2:-with without}
case $k in '' | *[!0-9]* | 0*) usage ;; esac
case $arms in with | without | 'with without') ;; *) usage ;; esac
[ $# -le 2 ] || usage
for c in claude docker jq; do command -v "$c" >/dev/null || { echo "$0: no $c command" >&2; exit 2; }; done

runs=$(mktemp -d)
# A copy for each arm: an edit of the checkout changes no run under way.
for a in with without; do
  mkdir "$runs/craft-$a"
  cp -R "$root/.claude-plugin" "$root/hooks" "$root/skills" "$root/rules.md" "$runs/craft-$a/"
done
rm -r "$runs/craft-without/skills/docker"
# Each workspace is made before the first session, so a failure costs nothing.
for i in $(seq "$k"); do for a in $arms; do setup "$runs/$a-$i"; done; done
n=0
for i in $(seq "$k"); do
  for a in $arms; do
    run "$runs/$a-$i" &
    n=$((n + 1))
    [ $((n % 10)) -ne 0 ] || wait
  done
done
wait
report
