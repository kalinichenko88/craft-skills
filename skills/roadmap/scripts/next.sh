#!/usr/bin/env bash
# Prints the goal milestone with its Done when, the free tasks per track,
# ranked — main path, bugs, secondary —, what holds the rest of the main path,
# the work in progress, and how many new lanes to give, then writes the overlap
# file for the lanes.md reader and prints its path and size as its last line.
#
#   next.sh [bug-label]
#
# The setting craft.lanes of git config, in the folder that the script runs in,
# says how many lanes the person runs at one time: a number above 0, or max for
# each task that can run. It is 3 when it is not set.
#
# The label defaults to bug. The file holds each candidate's body and the
# paths it cites, and the files of each piece of work in progress: an open
# PR's files (past 100, the whole list), else the compare of each linked
# branch with the default branch; an issue with neither gets "no diff yet" and
# its body.
#
# Needs only bash, git, gh and awk.

# shellcheck disable=SC2016 # the single-quoted $ are jq's and GraphQL's
set -euo pipefail

[ $# -le 1 ] || {
  sed -n "s/^#   ${0##*/}/usage: ${0##*/}/p" "$0" >&2
  exit 2
}
dir=$(dirname "$0")
lanes=$(git config --default 3 --get craft.lanes) || lanes=''
note=''
[[ $lanes =~ ^([1-9][0-9]*|max)$ ]] || {
  note="note: craft.lanes is \"$lanes\", not a number above 0 or max; 3 is taken"
  lanes=3
}

# graphql <fields> <filter>: one GraphQL query for the fields of the
# repository, each with an alias, filtered by gh's own --jq.
graphql() {
  gh api graphql -F owner='{owner}' -F name='{repo}' --jq "$2" \
    -f query="query(\$owner: String!, \$name: String!) { repository(owner: \$owner, name: \$name) { $1 } }"
}

prs=$(bash "$dir/read.sh" prs)
# The files of each open PR past 100: one query a round for 20 of them, each
# with its next page of 100 files, until none has one more. todo holds
# number<TAB>cursor, got holds f<TAB>number<TAB>path. As in read.sh, a tab or
# a line break in a path becomes a space: a path stays on its line.
todo=$(awk -F'\t' '$1 == "pr" && $6 > 100 { print $2 "\t" }' <<<"$prs")
got=''
while [ -n "$todo" ]; do
  q=''
  while IFS=$'\t' read -r n c; do
    q="$q p$n: pullRequest(number: $n) { number files(first: 100${c:+, after: \"$c\"}) { pageInfo { hasNextPage endCursor } nodes { path } } }"
  done < <(head -20 <<<"$todo")
  page=$(graphql "$q" '.data.repository[] | .number as $n
    | (.files.nodes[]? | "f\t\($n)\t\(.path | gsub("[\t\r\n]"; " "))"), (.files.pageInfo | select(.hasNextPage) | "\($n)\t\(.endCursor)")')
  got=$got$(grep '^f	' <<<"$page" || true)$'\n'
  todo=$({ sed 1,20d <<<"$todo"; grep -v '^f	' <<<"$page" || true; })
done
# Through stdin, not -v, which would read a backslash in a path as an escape.
prs=$(printf '%s%s\n' "$got" "$prs" | awk -F'\t' -v OFS='\t' '
  !NF { next }
  $1 == "f" { p = $0; sub(/^f\t[^\t]*\t/, "", p); if ($2 in f) f[$2] = f[$2] "," p; else f[$2] = p; next }
  $1 == "pr" && ($2 in f) { $5 = f[$2] } 1')
list=$(bash "$dir/read.sh" milestones)
issues=$(bash "$dir/read.sh" issues "${1:-bug}")
# The note on the goal is no part of the plan: a failed read of PRODUCT.md,
# as with a token that cannot read the code, leaves it out.
goal=$(bash "$dir/read.sh" goal) || goal=''
out=$(printf '%s\n%s\n%s\n%s\n' "$list" "$issues" "$prs" "$goal" | awk -F'\t' -v lanes="$lanes" -f "$dir/graph.awk" -f "$dir/next.awk")

# The paths a body cites: tokens with a / that end in .<extension>, URLs left out.
cites() {
  awk '{
    line = $0
    gsub(/https?:\/\/[^ \t)]*/, "", line)
    while (match(line, /[A-Za-z0-9_.\/-]+/)) {
      tok = substr(line, RSTART, RLENGTH)
      line = substr(line, RSTART + RLENGTH)
      sub(/\.+$/, "", tok)
      if (tok ~ /\// && tok ~ /\.[A-Za-z0-9]+$/ && !(tok in seen)) { seen[tok] = 1; all = all (all == "" ? "" : ", ") tok }
    }
  } END { if (all != "") print "cites: " all }'
}
# bodies <n>...: each line of the bodies of the issues, as <n><TAB><line>,
# from one query for every 20 issues.
bodies() {
  local q n
  while [ $# -gt 0 ]; do
    q=''
    for n in "${@:1:20}"; do q="$q i$n: issue(number: $n) { number body }"; done
    graphql "$q" '.data.repository[] | .number as $n | "\($n)\t" + (.body | gsub("\n"; "\n\($n)\t"))' || return
    shift $(($# < 20 ? $# : 20))
  done
}
# The bodies that the file can print, read once: each candidate's, and that
# of each piece of work in progress with no files of a PR, which gets its body
# when its branches give no diff either.
# shellcheck disable=SC2046 # one number per word
texts=$(bodies $(awk -F'\t' '$1 == "want" && ($2 == "cand" || ($2 == "wip" && $6 == "-")) && !seen[$3]++ { print $3 }' <<<"$out"))
# A body line that starts with == gets a space before it: in the file, == starts
# a section or an entry.
body() { awk -F'\t' -v n="$1" '$1 == n { sub(/^[^\t]*\t/, ""); sub(/^==/, " =="); print }' <<<"$texts"; }
default=''
# A branch that cannot be compared, as one in a fork, has no diff yet.
diff_of() {
  local b
  for b in ${1//,/ }; do
    gh api "repos/{owner}/{repo}/compare/$default...$b" --jq '.files[]?.filename' 2>/dev/null || true
  done | awk '!seen[$0]++' | paste -sd, -
}

file=$(mktemp "${TMPDIR:-/tmp}/next.XXXXXX")
{
  echo '== Candidates'
  while IFS=$'\t' read -r _ _ n title track ms; do
    echo "==> #$n $title [$track, $ms]"
    text=$(body "$n")
    cites <<<"$text"
    printf '%s\n' "$text"
  done < <(grep '^want	cand	' <<<"$out" || true)
  echo '== Work in progress'
  # wip: title, busy, files, branches; pr: author, files.
  while IFS=$'\t' read -r _ kind n a b c d; do
    if [ "$kind" = pr ]; then
      echo "==> PR #$n by $a"
      [ "$b" = - ] || echo "files: ${b//,/, }"
      continue
    fi
    echo "==> #$n $a [$b]"
    files=$c
    if [ "$files" = - ] && [ "$d" != - ]; then
      [ -n "$default" ] || default=$(gh api 'repos/{owner}/{repo}' --jq .default_branch)
      files=$(diff_of "$d")
    fi
    if [ -n "$files" ] && [ "$files" != - ]; then
      echo "files: ${files//,/, }"
    else
      echo 'no diff yet'
      body "$n"
    fi
  done < <(grep -E '^want	(wip|pr)	' <<<"$out" || true)
  echo '== end'
} >"$file"

grep -v '^want	' <<<"$out" || true
[ -z "$note" ] || echo "$note"
echo "overlap: $file ($((($(wc -c <"$file") + 1023) / 1024)) KB)"
