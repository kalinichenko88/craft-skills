#!/usr/bin/env bash
# Prints the paid runs that are due before a release (#652), and calls no
# model:
#   - for Claude Code and for Codex, each case of tests/flows_eval.sh whose
#     text changed between its last run there and HEAD, with the cost of that
#     run, what changed, and the command that runs them all. The text of a
#     case is rules.md, hooks/ and the skills that `tests/flows_eval.sh
#     --cases` names for it, but no README.md of a skill. A case with no run
#     on record is due too, and so is one whose commit this clone does not
#     hold;
#   - each other eval of a skill with no case, whose text changed since the
#     last release tag.
#
#   due.sh
#
# It reads tests/flows_runs.tsv, where `tests/flows_eval.sh --record` writes
# the last run of each case on each host, and the commits through git. It runs
# from any directory of a checkout.
#
# Needs bash, git and awk.

set -euo pipefail

[ $# -eq 0 ] || {
  sed -n "s/^#   ${0##*/}/usage: ${0##*/}/p" "$0" >&2
  exit 2
}
cd "$(git rev-parse --show-toplevel)"
runs=tests/flows_runs.tsv

# changed <commit>: each part of the text that differs between it and HEAD.
changed() {
  git diff --no-renames --name-only "$1" HEAD -- rules.md hooks skills ':(exclude,glob)skills/*/README.md' |
    awk -F/ '{ part = $1 == "skills" ? $1 "/" $2 "/" : $1 == "hooks" ? "hooks/" : $0 } !seen[part]++ { print part }'
}

cases=$(tests/flows_eval.sh --cases)
# One diff for each commit of the table, and a run of all cases has one commit.
changes=$(awk -F '\t' 'NR > 1 && !seen[$4]++ { print $4 }' "$runs" | while read -r commit; do
  if git cat-file -e "$commit^{commit}" 2>/dev/null; then
    changed "$commit" | awk -v c="$commit" '{ print c "\t" $0 }'
  else
    printf '%s\t?\n' "$commit"
  fi
done)

for host in claude codex; do
  awk -F '\t' -v host="$host" '
    FNR == 1 { file++ }
    file == 1 { if (NF) parts[$1] = parts[$1] " " $2; next }
    file == 2 { split($0, f, " "); order[++total] = f[1]; skills[f[1]] = f[3]; next }
    $2 == host { commit[$1] = $4; cost[$1] = $6 }
    END {
      for (i = 1; i <= total; i++) {
        c = order[i]; why = ""
        if (!(c in commit)) why = " no run on record"
        else if (parts[commit[c]] == " ?") why = " no commit " commit[c] " in this clone"
        else {
          n = split(parts[commit[c]], p, " ")
          for (j = 1; j <= n; j++) {
            s = p[j]; sub(/^skills\//, "", s); sub(/\/$/, "", s)
            if (p[j] !~ /^skills\// || index("," skills[c] ",", "," s ",")) why = why " " p[j]
          }
          if (why != "") why = why " since " commit[c]
        }
        if (why == "") continue
        due = due " " c; count++
        price = (cost[c] + 0 ? "$" cost[c] : "no price")
        sum += cost[c]; if (price == "no price") none++
        lines = lines sprintf("%-9s %-8s %s\n", c, price, substr(why, 2))
      }
      printf "== %s: %d of %d cases due", (host == "claude" ? "Claude Code" : "Codex"), count, total
      if (host == "claude" && count) printf ", $%.2f%s", sum, (none ? " and " none " with no price" : "")
      print ""
      if (count) printf "%srun: tests/flows_eval.sh --record%s%s\n", lines, (host == "codex" ? " --codex" : ""), due
    }' <(printf '%s\n' "$changes") <(printf '%s\n' "$cases") "$runs"
done

last=$(git describe --tags --abbrev=0 --match 'v[0-9]*')
echo "== Other evals whose text changed since $last"
changed "$last" | awk '
  $0 == "skills/writing/" { print "tests/writing_eval.sh: " $0; n++ }
  $0 == "skills/go-conventions/" { print "tests/go_conventions_eval.sh: " $0; n++ }
  $0 ~ /^skills\/(typescript|react)-conventions\/$/ { print "tests/skill_load_eval.sh: " $0; n++ }
  END { if (!n) print "none" }'
