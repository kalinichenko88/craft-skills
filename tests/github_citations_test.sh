#!/usr/bin/env bash
# Runs map-citations.sh of the github skill on the bodies of four issues as
# they were before the merge of #537, and on the hunks of that merge, both
# recorded in tests/fixtures/github/citations-537.*. #900 to #906 and the files
# under made-up/ are made up, for the rules that those bodies do not show. The
# table of #903 and #904 is the one of #653, and the hunks of
# skills/review-loop/README.md are those of #693, which gave its rows wrong
# lines (#701).
# Its last case has the bodies of scout-715.json, at the merge of #715.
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
  jq -r '.[].body' "$fixtures/citations-537.json" | grep -oE '[A-Za-z0-9_.-]+(/[A-Za-z0-9_.-]+)+\.[a-z]+' |
    grep -vE '^\./|renamed\.sh'
} | sort -u | while IFS= read -r f; do
  mkdir -p "$repo/$(dirname "$f")"
  awk 'BEGIN { for (i = 1; i <= 400; i++) print "line " i }' >"$repo/$f"
done
echo 'line 1' >"$repo/made-up/one.sh"
# The merge deletes line 20 of made-up/move.sh, which reads as a file
# header in the diff, as "--- note", and its next hunk is still its own. A
# line of a file that the merge adds reads as one too: made-up/b/two.sh stays
# out of the changed files.
sed -i.bak '20s/.*/-- note/' "$repo/made-up/move.sh" && rm "$repo/made-up/move.sh.bak"
sed -i.bak '20s/.*/++ b\/made-up\/b\/two.sh/' "$repo/made-up/gone.sh" && rm "$repo/made-up/gone.sh.bak"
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
# A file that the merge renames: each line of its old path is changed.
git -C "$repo" mv made-up/gone.sh made-up/renamed.sh
commit Merge
merge=$(git -C "$repo" rev-parse HEAD)
# A commit on top of the merge moves line 1 of a cited file: the script maps
# through the merge alone, so the expected lines do not change.
sed -i.bak '1d' "$repo/tests/rules_decision_eval.sh" && rm "$repo/tests/rules_decision_eval.sh.bak"
commit 'After the merge'
oid() { printf '{"mergeCommit":{"oid":"%s"}}' "$1" >"$tmp/pr.json"; }
# The file of collect.sh, at its limit: it holds no body of an open issue, as
# after the merge of #636 (#638). The script reads the bodies from GitHub.
cp "$fixtures/citations-537.json" "$tmp/open-issues.json"
printf '%s\n' '== Bodies' '' '== end: 0 entries' '' '== Left out' '' 'These hits have no entry: #318 #376 #377 #527 #900' >"$tmp/full"
map() { cp "$tmp/full" "$tmp/collected"; (cd "$repo" && bash "$scripts/map-citations.sh" "$tmp/collected" '#537' 2>&1); }

oid "$merge"
out=$(map)
check 'map-citations.sh gives each citation of a changed file its new line' \
  "$(cat "$fixtures/citations-537.out")" "$(sed '/^== end: [0-9]* citations$/q' <<<"$out")"
check 'map-citations.sh appends the citations to the file, and nothing else' \
  "$(cat "$tmp/full"; echo; cat "$fixtures/citations-537.out")" "$(cat "$tmp/collected")"
grep -q '^issue list --state open --limit 100000 ' "$tmp/calls" || fail 'map-citations.sh lists each open issue, not the 30 that gh gives'
(cd "$repo" && stops map-citations.sh 1 "$tmp/collected" 537)

# The files that the merge changed are for a reader of a line with no path or
# with several files: with no such line, the section does not list them.
jq '[.[] | select(.number == 905)]' "$fixtures/citations-537.json" >"$tmp/open-issues.json"
check 'map-citations.sh lists the changed files only for a line that needs them' \
  "$(printf '== Lines after the merge of PR #537\n\n'; sed -n '/^#905 /,$p' "$fixtures/citations-537.out" | sed 's/^== end: .*/== end: 2 citations/')" "$(map)"
while IFS='|' read -r body line; do
  jq -n --arg b "$body" '[{number: 910, title: "One line", labels: [], body: $b}]' >"$tmp/open-issues.json"
  out=$(map)
  [[ $out == *$'\n  made-up/move.sh\n'* && $out == *"$line"* ]] || fail "map-citations.sh lists the changed files for \"$line\"" "$out"
done <<'CASES'
The call at `:31` has no path.|:31 — no path
The call is in `move.sh:12`.|move.sh:12 — several files
CASES
echo '[]' >"$tmp/open-issues.json"
check 'map-citations.sh says that no open issue has a citation to map' \
  "$(printf '== Lines after the merge of PR #537\n\nnone\n== end: 0 citations')" "$(map)"
cp "$fixtures/citations-537.json" "$tmp/open-issues.json"

# A PR with no merge commit, and a merge commit that the checkout does not
# hold: the script stops, and the file stays as it was.
for case in 'no merge commit|null|PR #537 has no merge commit: it is not merged' \
  'a merge commit not fetched|0123456789abcdef0123456789abcdef01234567|this directory is not a checkout that holds the merge commit'; do
  IFS="|" read -r name given want <<<"$case"
  if [ "$given" = null ]; then echo '{"mergeCommit":null}' >"$tmp/pr.json"; else oid "$given"; fi
  out=$(map) && fail "map-citations.sh exits 0 for $name" "$out"
  case $out in "$want"*) ;; *) fail "map-citations.sh says why it stops for $name" "$out" ;; esac
  cmp -s "$tmp/full" "$tmp/collected" || fail "map-citations.sh changes the file for $name"
done

# A failed read of the open issues is an error, not "none".
oid "$merge"
out=$(export FAKE_FAIL='issue list'; map) && fail 'map-citations.sh exits 0 when gh cannot list the issues' "$out"
cmp -s "$tmp/full" "$tmp/collected" || fail 'map-citations.sh changes the file when gh cannot list the issues'

# The lines that name a file that the merge deleted or renamed: the bodies of 40
# issues at the merge of #715, which deleted tests/text_size.txt and its test.
# Five of them tell the reader to change that file, and a scout missed two
# (#724), and the first paragraph of each dates its lines with a commit. #920
# and #921 are made up, for the rules that those bodies do not show.
repo=$tmp/repo-715
git init -q "$repo"
mkdir -p "$repo/tests" "$repo/a" "$repo/b"
for f in tests/text_size.txt tests/text_size_test.sh tests/rules_pins.txt a/old.sh a/moved.sh a/run.sh b/run.sh; do
  printf '%s\n' "$f" 'line 2' 'line 3' >"$repo/$f"
done
commit Parent
git -C "$repo" rm -q tests/text_size.txt tests/text_size_test.sh a/run.sh
git -C "$repo" mv a/old.sh a/new.sh
git -C "$repo" mv a/moved.sh b/moved.sh
commit Merge
oid "$(git -C "$repo" rev-parse HEAD)"
jq '. + [{number: 920, title: "The check fails on a new text", labels: [], body: ([
  "`text_size.txt` is a short name, `run.sh` is one of two files, and `b/run.sh` stays.",
  "At 5ed8f55, `tests/text_size.txt` had 78 lines.",
  "`moved.sh` is still the short name of the file.",
  "`a/moved.sh` is its old path.",
  "",
  "```", "cat tests/text_size.txt", "```",
  "",
  "`a/old.sh:2`, `./a/old.sh` and `tests/text_size.txt` are in one line."] | join("\n"))},
  {number: 921, title: "tests/text_size_test.sh:2 fails", labels: [], body: "`:3` is a line of no path."}]' \
  "$fixtures/scout-715.json" >"$tmp/open-issues.json"
check 'map-citations.sh gives each line that names a deleted or renamed file' \
  "$(cat "$fixtures/citations-715.out")" "$(map | sed '1,/^== end: [0-9]* citations$/d')"
check 'map-citations.sh maps no line of a title, and takes no path from it' \
  '  :3 — no path' "$(sed -n '/^#921 /,/^[#=]/{/^  /p;}' "$tmp/collected")"
! grep -q 'deleted or renamed' "$tmp/collected" || fail 'map-citations.sh keeps those lines out of the file of the scout'

out=$(cd "$repo" && bash "$scripts/map-citations.sh" "$tmp/no-file" 537 2>&1) && fail 'map-citations.sh exits 0 with no file of collect.sh' "$out"
[ ! -e "$tmp/no-file" ] || fail 'map-citations.sh makes the file that it does not find'

echo 'github_citations_test: ok'
