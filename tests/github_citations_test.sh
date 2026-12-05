#!/usr/bin/env bash
# Runs map-citations.sh of the github skill on the bodies of four issues as
# they were before the merge of #537, and on the hunks of that merge, both
# recorded in tests/fixtures/github/citations-537.*. #900, #901 and the files
# under made-up/ are made up, for the rules that those bodies do not show.
# Each line of #318, #376, #377 and #527 that the script moves is the line
# that was corrected by hand after that merge (#538).

set -eu

# shellcheck source=tests/github_harness.sh
. "$(dirname "$0")/github_harness.sh"

# The parent: a file of 400 numbered lines for each path that the diff or a
# body names. The merge puts the new count of lines of each hunk in the place
# of its old lines, the last hunk of a file first.
repo=$tmp/repo
git init -q "$repo"
{
  sed -n 's/^--- a\///p' "$fixtures/citations-537.diff"
  grep -oE '[A-Za-z0-9_.-]+(/[A-Za-z0-9_.-]+)+\.[a-z]+' "$fixtures/citations-537.md"
} | sort -u | while IFS= read -r f; do
  mkdir -p "$repo/$(dirname "$f")"
  awk 'BEGIN { for (i = 1; i <= 400; i++) print "line " i }' >"$repo/$f"
done
commit() { git -C "$repo" add -A && git -C "$repo" -c user.name=t -c user.email=t -c commit.gpgsign=false commit -q -m "$1"; }
commit Parent
awk '/^--- / { f = ($0 == "--- /dev/null") ? "" : substr($0, 7) }
  /^@@ / && f != "" { split($2, o, ","); split($3, w, ","); print f, substr(o[1], 2), ((2 in o) ? o[2] : 1), ((2 in w) ? w[2] : 1) }' \
  "$fixtures/citations-537.diff" | sort -k1,1 -k2,2nr | while read -r f a b d; do
  awk -v a="$a" -v b="$b" -v d="$d" 'function add(j) { for (j = 1; j <= d; j++) print "new" }
    b == 0 && NR == a { print; add(); next }
    b > 0 && NR == a { add() }
    b > 0 && NR >= a && NR < a + b { next }
    { print }' "$repo/$f" >"$repo/$f.new"
  mv "$repo/$f.new" "$repo/$f"
done
commit Merge
merged() { printf '{"mergeCommit":{"oid":"%s"}}' "$(git -C "$repo" rev-parse HEAD)" >"$tmp/pr.json"; }
map() { cp "$fixtures/citations-537.md" "$tmp/collected"; bash "$scripts/map-citations.sh" "$tmp/collected" 537 "$repo" 2>&1; }

merged
out=$(map)
check 'map-citations.sh gives each citation of a changed file its new line' "$(cat "$fixtures/citations-537.out")" "$out"
check 'map-citations.sh appends what it prints to the file' \
  "$(cat "$fixtures/citations-537.md"; echo; echo "$out")" "$(cat "$tmp/collected")"
stops map-citations.sh 1 "$tmp/collected" 537 "$repo"

# A PR with no merge commit, and a tree whose HEAD lacks the merge: the
# script stops, and the file stays as it was.
for case in 'no merge commit|PR #537 has no merge commit: it is not merged' \
  'an old tree|the HEAD of '"$repo"' does not hold the merge'; do
  IFS='|' read -r name want <<<"$case"
  merged
  case $name in
    'no merge commit') echo '{"mergeCommit":null}' >"$tmp/pr.json" ;;
    'an old tree') git -C "$repo" checkout -q --detach HEAD^ ;;
  esac
  out=$(map) && fail "map-citations.sh exits 0 for $name" "$out"
  case $out in "$want"*) ;; *) fail "map-citations.sh says why it stops for $name" "$out" ;; esac
  cmp -s "$fixtures/citations-537.md" "$tmp/collected" || fail "map-citations.sh changes the file for $name"
done

echo 'github_citations_test: ok'
