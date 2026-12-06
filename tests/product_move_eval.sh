#!/usr/bin/env bash
# Measures #379: a first architecture file that moves a decisions file into
# ADRs and PDRs, and whether the session loads craft:product before it writes
# the PDRs. The project is the site of tests/fixtures/product/main, with
# tests/fixtures/product/decisions.md as docs/decisions.md: numbered
# decisions about the code and about the product, and no docs/ARCHITECTURE.md
# or docs/PRODUCT.md. The person asks for the first file and the move, and
# nobody answers questions.
#
# A run passes when the main session loads craft:product before the first
# write of a file in docs/pdr/ or of docs/PRODUCT.md, by the session or a
# subagent, with Write, Edit, or a redirect or a tee in Bash. It fails when that write comes first, and it is skipped when the
# run writes neither. An INFO line gives the skills that the run loads, and
# the files that it writes under docs/.
#
# Each run is one opus session with the plugin of this checkout, the project
# settings only, no MCP server and no Codex login (#526), and a budget of $6.
# Its runs call the model, so they cost tokens and are not part of `make
# check`: run it by hand after a change to skills/architecture/first-file.md,
# to *The files* of skills/architecture/SKILL.md, or to the description of
# craft:product. tests/product_move_checks_test.sh runs its checks in
# `make check`.
#
# Usage: tests/product_move_eval.sh [runs, default 5]
#        tests/product_move_eval.sh --check <runs folder>

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
fixture=$root/tests/fixtures/product
usage() { echo "usage: $0 [runs, at least 1] | --check <runs folder>" >&2; exit 2; }
ask='Use the craft:architecture skill to write the first architecture file of this project. Move the decisions of docs/decisions.md as you do it: the decisions about the code into ADRs, and the decisions about the product into PDRs and a new docs/PRODUCT.md. No one can answer questions in this run: take a yes for each offer and each item.'

# record <dir>: <dir>.events holds each tool call of the session, as its
# tool's name and its command, path or skill, one line each. A call of a
# subagent starts with sub.
record() {
  jq -r 'select(.type == "assistant") | (if .parent_tool_use_id then "sub" else "" end) as $sub
    | .message.content[] | select(.type == "tool_use")
    | $sub + .name + "\t" + ((.input.command // .input.file_path // .input.skill // .input.description // "") | tostring | gsub("\n"; "; "))' \
    "$1.jsonl" >"$1.events"
}

# check <dir>: the verdict of one run from <dir>.events, and its INFO line.
check() {
  if jq -e 'select(.type == "result") | .is_error == true' "$1.jsonl" >/dev/null 2>&1; then
    echo "ERROR $(basename "$1"): the session ended in an error"
    return
  fi
  awk -F'\t' -v q="'" '
    BEGIN { p = "[^ ;&|\"" q "<>]"; to = "(> *|tee( +-a)? +)[\"" q "]?" p "*docs/" p "+" }
    # wrote(): the paths under docs/ that the call writes, with a space before
    # each, by a Write or an Edit, or by a redirect or a tee of a Bash call.
    function wrote(s,   t, out) {
      if ($1 ~ /^(sub)?(Write|Edit)$/) {
        if (s !~ /(^|\/)docs\//) return ""
        sub(/.*\/docs\//, "docs/", s); sub(/^docs\//, "docs/", s); files[s] = 1; return " " s
      }
      if ($1 !~ /^(sub)?Bash$/) return ""
      while (match(s, to)) {
        t = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
        sub(/.*docs\//, "docs/", t); files[t] = 1; out = out " " t
      }
      return out
    }
    $1 == "Skill" && $2 ~ /(^|:)product$/ && !first { loaded = 1 }
    $1 ~ /Skill$/ { skills = skills " " ($1 ~ /^sub/ ? "sub:" : "") $2 }
    { w = wrote($2) }
    w ~ / docs\/(pdr\/|PRODUCT\.md( |$))/ && !first { first = NR }
    END {
      if (!first) v = "SKIP: no write of a PDR or of docs/PRODUCT.md"
      else if (loaded) v = "PASS: craft:product loaded before the first write of a PDR or of docs/PRODUCT.md"
      else v = "FAIL: a PDR or docs/PRODUCT.md written with no load of craft:product before it"
      n = 0; for (f in files) n++
      printf "%s %s: %s\n", substr(v, 1, index(v, ":") - 1), name, substr(v, index(v, ":") + 2)
      printf "  INFO skills:%s; %d files written under docs/\n", (skills == "" ? " none" : skills), n
    }' name="$(basename "$1")" "$1.events"
}

if [ "${1:-}" = --check ]; then
  [ "$#" -eq 2 ] && [ -d "$2" ] || usage
  for e in "$2"/*.events; do check "${e%.events}"; done
  exit 0
fi
[ "$#" -le 1 ] || usage
n=${1:-5}
case $n in '' | *[!0-9]* | 0) usage ;; esac
command -v claude >/dev/null || { echo "$0: no claude command" >&2; exit 2; }

# run <i>: one session in its own copy of the project.
run() {
  local w=$runs/run$1
  mkdir -p "$w/docs" "$w.codex"
  cp -R "$fixture/main/." "$w"
  cp "$fixture/decisions.md" "$w/docs/decisions.md"
  git -C "$w" init -q -b main
  git -C "$w" add .
  git -C "$w" -c user.name=eval -c user.email=eval@example.com commit -qm 'chore: start'
  (cd "$w" && CODEX_HOME="$w.codex" claude -p --strict-mcp-config --model opus --setting-sources project \
    --settings '{"language":"English"}' --plugin-dir "$root" --output-format stream-json --verbose \
    --max-budget-usd 6 --dangerously-skip-permissions "$ask") >"$w.jsonl" 2>&1 || true
  record "$w"
}

runs=$(mktemp -d)
for i in $(seq "$n"); do run "$i" & done
wait
for i in $(seq "$n"); do
  printf 'run%s: %s\n' "$i" "$(jq -r 'select(.type == "result") | "\(.subtype), $\(.total_cost_usd)"' "$runs/run$i.jsonl" 2>/dev/null)"
  check "$runs/run$i"
done
echo "runs: $runs"
