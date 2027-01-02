#!/usr/bin/env bash
# Prints the paid runs that are due before a release (#652), and calls no
# model:
#   - for Claude Code and for Codex, each case of tests/flows_eval.sh whose
#     text changed between its last run there and HEAD, that failed in half of
#     the runs then or more, or that has no run on record: the cost of a run,
#     the reason, and the command that runs them all. The text of a case is
#     rules.md, hooks/ and the skills that `tests/flows_eval.sh --cases` names
#     for it, but no README.md of a skill. A run in Codex has no cost on
#     record;
#   - the evals of craft:writing and of the conventions skills, which have no
#     case, when the text of the skill changed since the last release tag.
#
#   due.sh [<base>]
#
# With <base>, the commit that an earlier pass of the same release covered, it
# prints of these only the ones whose text changed after <base>: the person
# answered for the others in that pass.
#
# It reads tests/flows_runs.tsv, where `tests/flows_eval.sh --record` writes
# the last run of each case on each host, and the commits through git. A
# commit that the clone does not hold stops it. It runs from any directory of
# a checkout.
#
# Needs bash, git and awk.

set -euo pipefail

[ $# -le 1 ] || {
  sed -n "s/^#   ${0##*/}/usage: ${0##*/}/p" "$0" >&2
  exit 2
}
cd "$(git rev-parse --show-toplevel)"
runs=tests/flows_runs.tsv
cases=$(tests/flows_eval.sh --cases)
base=${1:-}
last=$(git describe --tags --abbrev=0 --match 'v[0-9]*')

# The commits of the table, the tag and <base>, each with its tree. One
# diff-tree then gives the paths that differ between each tree and the one of
# HEAD, under a line with the two trees.
refs=$(awk -F '\t' 'NR > 1 && !seen[$4]++ { print $4 }' "$runs" && printf '%s\n' "$last" ${base:+"$base"})
trees=$(awk '{ print $0 "^{tree}" }' <<<"$refs" | xargs git rev-parse)
head=$(git rev-parse 'HEAD^{tree}')
changes=$(awk -v head="$head" '{ print $0, head }' <<<"$trees" |
  git diff-tree --stdin -r --no-renames --name-only -- rules.md hooks skills ':(exclude,glob)skills/*/README.md')

awk -v last="$last" -v base="$base" '
  FNR == 1 { file++ }
  file == 1 { tree[$1] = $2; next }
  file == 2 && /^[0-9a-f]+ [0-9a-f]+$/ { at = $1; next }
  file == 2 && NF {
    part = $0
    if (sub(/^hooks\/.*/, "", part)) part = "hooks/"
    else if (split($0, p, "/") > 1) part = p[1] "/" p[2] "/"
    if (!seen[at, part]++) parts[at] = parts[at] " " part
  }
  file == 2 { next }
  file == 3 { order[++total] = $1; skills[$1] = $3; next }
  FNR > 1 { commit[$2, $1] = $4; cost[$2, $1] = $6; split($7, r, "/"); failed[$2, $1] = (2 * r[1] <= r[2] ? $7 : "") }
  # changed <commit> <case>: the parts of its text that changed since then.
  function changed(at, c,    n, p, j, s, text) {
    n = split(parts[tree[at]], p, " ")
    for (j = 1; j <= n; j++) {
      s = p[j]; sub(/^skills\//, "", s); sub(/\/$/, "", s)
      if (p[j] !~ /^skills\// || index("," skills[c] ",", "," s ",")) text = text p[j] " "
    }
    return text
  }
  # why <host> <case>: the reason that the case is due there, or nothing.
  function why(h, c,    text) {
    if (base != "" && changed(base, c) == "") return ""
    if (!((h, c) in commit)) return "no run on record"
    text = changed(commit[h, c], c)
    if (text != "") text = text "since " commit[h, c]
    if (failed[h, c] != "") text = text (text == "" ? "" : ", and ") "it passed in " failed[h, c] " of its last runs"
    return text
  }
  function host(h, name, flag,    i, c, text, n, sum, none, due, lines) {
    for (i = 1; i <= total; i++) {
      c = order[i]; text = why(h, c)
      if (text == "") continue
      n++; due = due " " c; sum += cost[h, c]
      if (cost[h, c] + 0 == 0) none++
      lines = lines sprintf("%-9s %-8s %s\n", c, (cost[h, c] + 0 ? "$" cost[h, c] : "no price"), text)
    }
    printf "== %s: %d of %d cases due", name, n, total
    if (sum) printf ", $%.2f%s", sum, (none ? " and " none " with no price" : "")
    print ""
    if (n) printf "%srun: tests/flows_eval.sh --record%s%s\n", lines, flag, due
  }
  END {
    host("claude", "Claude Code", ""); host("codex", "Codex", " --codex")
    if (base == "") base = last
    print "== Evals of writing and the conventions skills, whose text changed since " base
    n = split(parts[tree[base]], p, " ")
    for (j = 1; j <= n; j++) {
      if (p[j] == "skills/writing/") text = "tests/writing_eval.sh"
      else if (p[j] == "skills/go-conventions/") text = "tests/go_conventions_eval.sh tests/skill_load_eval.sh"
      else if (p[j] ~ /^skills\/.*-conventions\/$/) text = "tests/skill_load_eval.sh"
      else continue
      print p[j] ": " text; found++
    }
    if (!found) print "none"
  }' <(paste -d ' ' <(echo "$refs") <(echo "$trees")) <(echo "$changes") <(echo "$cases") "$runs"
