#!/usr/bin/env bash
# Runs growth.sh of the release skill on a repository that it builds, with a
# tag and five commits after it: a feat with a new skill and two equal
# fixtures, a breaking fix that makes a fixture equal to three older ones, a
# docs commit that takes the last name of a document away, a subject with no
# type, and a refactor that removes lines. The tree holds equal files of 200
# bytes and of 201, a document that only its own text names, a binary file,
# and paths with a colon and with a non-ASCII name. The script runs from a
# folder below the root, with a changed and an untracked file in the working
# tree, which it must not read. Then a wrong call, a ref that is no commit,
# and a ref with no commit after it.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
# A person's color.ui=always must not reach what the script reads from git; it
# goes after any configuration the environment already gives git.
n=${GIT_CONFIG_COUNT:-0}
export "GIT_CONFIG_KEY_$n=color.ui" "GIT_CONFIG_VALUE_$n=always" GIT_CONFIG_COUNT=$((n + 1))
growth=$root/.claude/skills/release/scripts/growth.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fail() {
  printf 'FAIL: %s\n' "$1"
  [ -z "${2:-}" ] || printf '%s\n' "$2"
  exit 1
}
check() { [ "$2" = "$3" ] || fail "$1" "$(printf 'want:\n%s\ngot:\n%s' "$2" "$3")"; }
# -f, so that a global gitignore cannot drop a file the test needs.
commit() { git -C "$repo" add -A -f && git -C "$repo" commit -qm "$1"; }
# big <letter> <bytes>: one line of that many bytes, the newline included.
big() { printf "%$(($2 - 1))s\n" '' | tr ' ' "$1"; }
# part <heading start>: that part of $out, without its heading.
part() { awk -v h="== $1" 'index($0, h) == 1 { on = 1; next } /^== / { on = 0 } on && NF' <<<"$out"; }

repo=$tmp/repo
mkdir -p "$repo"
git -C "$repo" init -q -b main
git -C "$repo" config user.name test
git -C "$repo" config user.email test@example.com
git -C "$repo" config core.quotePath true
cd "$repo"

mkdir -p skills/a/scripts hooks tests/fixtures/a docs/plans
seq 3 >rules.md
seq 4 >skills/a/SKILL.md
seq 2 >skills/a/README.md
seq 2 >skills/a/scripts/run.sh
seq 5 >hooks/h.sh
seq 2 >tests/a_test.sh
for f in one two four; do big X 201 >tests/fixtures/a/$f.json; done
big Z 201 >tests/fixtures/a/three.json
big E 200 >tests/fixtures/a/e1
big E 200 >tests/fixtures/a/e2
seq 2 >docs/plans/old-plan.md
seq 2 >docs/kept.md
echo 'see self.md' >docs/self.md
echo 'read заметка.md' >docs/guide.md
seq 2 >docs/заметка.md
printf '%s\n' 'see docs/kept.md' 'and guide.md' >README.md
commit 'chore: start'
git tag v1

mkdir -p skills/b tests/fixtures/b/x tests/fixtures/b/y
seq 5 >skills/b/SKILL.md
seq 2 >skills/b/side.md
big Y 201 >tests/fixtures/b/x/copy.json
big Y 201 >tests/fixtures/b/y/copy.json
seq 3 >tests/b_eval.sh
commit 'feat(b): add the skill b'

printf '%s\n' 1 2 3 x y >skills/a/SKILL.md
seq 5 >tests/a_test.sh
mkdir -p scenarios/a
seq 2 >scenarios/a/flow.md
big X 201 >tests/fixtures/a/three.json
commit 'fix(a)!: correct a'

echo 'and guide.md' >README.md
seq 3 >docs/new-plan.md
seq 2 >docs/named.md
echo 'and named.md and pic.bin' >>docs/guide.md
printf '\0\1\2' >docs/pic.bin
mkdir -p 'docs/a:b' notes
seq 4 >'docs/a:b/colon.md'
echo 'see colon.md' >'notes/x:y.md'
commit 'docs: drop a link'

seq 1 >Makefile
commit 'Tidy up'

seq 1 >tests/b_eval.sh
git rm -q hooks/h.sh
commit 'refactor: shrink'

# The working tree: the script reads the commits, so none of this counts.
seq 50 >>skills/a/SKILL.md
big X 201 >tests/fixtures/a/five.json
echo 'see old-plan.md' >untracked.md

out=$(cd tests && bash "$growth" v1) || fail 'the script exits with 0' "$out"
check 'the first line' "Growth v1..HEAD at $(git rev-parse HEAD | cut -c1-7), 5 commits" "$(head -n 1 <<<"$out")"
check 'the net lines, by type and kind' \
  'type      commits      text   scripts     tests  fixtures scenarios      docs     other
feat            1         7         0         3         2         0         0         0
fix             1         1         0         3         0         2         0         0
refactor        1         0        -5        -2         0         0         0         0
docs            1         0         0         0         0         0         9         1
other           1         0         0         0         0         0         0         1
total           5         8        -5         4         2         2         9         2' "$(part 'net lines')"
check 'the ten places, a fixture folder as one, and the rest' \
  '      +5  skills/b/SKILL.md
      +4  docs/a:b/colon.md
      +3  docs/new-plan.md
      +3  tests/a_test.sh
      +2  docs/named.md
      +2  scenarios/a/flow.md
      +2  skills/b/side.md
      +2  tests/fixtures/b/
      +1  Makefile
      +1  docs/guide.md
and 3 more places with +3' "$(part 'the places')"
check 'the text of the skills: a README is no text, and rules.md did not change' \
  'a                              8 ->      10  (+2)
b                            new ->      14
new skills 14, change of the old ones +2, removed 0' "$(part 'the text')"
check 'the copies: above 200 bytes, and the ones that came after the tag' \
  'groups 2, extra files 4, bytes in them 804; files that became a copy after v1: 3
after v1: 2 in tests/fixtures/b/
after v1: 1 in tests/fixtures/a/
     603 extra bytes, 4 equal files: tests/fixtures/a/four.json tests/fixtures/a/one.json tests/fixtures/a/three.json and 1 more
     201 extra bytes, 2 equal files: tests/fixtures/b/x/copy.json tests/fixtures/b/y/copy.json' "$(part 'copies')"
check 'the documents with no name: one lost its name, one is new, one names itself' \
  'files 4, bytes 26; files that became one after v1: 2
after v1: docs/kept.md
after v1: docs/new-plan.md
       3  docs/
       1  docs/plans/' "$(part 'documents')"

# A skill that the window removes, and no place that grew.
rm tests/fixtures/a/five.json untracked.md
git checkout -q -- skills/a/SKILL.md
git rm -q -r skills/b
commit 'chore: remove b'
out=$(bash "$growth" HEAD~1) || fail 'a window with one commit' "$out"
check 'a removed skill' \
  'b                             14 ->    gone
new skills 0, change of the old ones +0, removed 14' "$(part 'the text')"
check 'no place grew' 'none' "$(part 'the places')"

out=$(bash "$growth" HEAD) || fail 'a ref with no commit after it' "$out"
check 'no commit: the first line' "Growth HEAD..HEAD at $(git rev-parse HEAD | cut -c1-7), 0 commits" "$(head -n 1 <<<"$out")"
check 'no commit: the table has only its total' \
  'type      commits      text   scripts     tests  fixtures scenarios      docs     other
total           0         0         0         0         0         0         0         0' "$(part 'net lines')"
check 'no commit: nothing became a copy' \
  'groups 2, extra files 4, bytes in them 804; files that became a copy after HEAD: 0' "$(part 'copies' | head -n 1)"

code=0
err=$(bash "$growth" 2>&1) || code=$?
check 'no argument: exit 2' 2 "$code"
check 'no argument: the usage' 'usage: growth.sh <ref>' "$err"
code=0
err=$(bash "$growth" v1 v2 2>&1) || code=$?
check 'two arguments: exit 2' "2 usage: growth.sh <ref>" "$code $err"
for ref in nope --all; do
  code=0
  err=$(bash "$growth" "$ref" 2>&1) || code=$?
  check "$ref is no commit" "2 growth.sh: $ref is no commit of this repository" "$code $err"
done

echo "release_growth_test: ok"
