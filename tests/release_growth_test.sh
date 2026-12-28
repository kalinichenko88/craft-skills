#!/usr/bin/env bash
# Runs growth.sh of the release skill on a repository that it builds, with a
# tag and five commits after it: a feat with a new skill, two equal fixtures
# and a fixture equal to an old one; a breaking fix with no scope that
# changes rules.md and makes a fixture equal to three older ones; a docs
# commit that takes the last name of a document away; a subject with no
# type; and a refactor that removes lines and moves a test into a skill. The
# tree holds equal files of 200 bytes and of 201, a document that only its
# own text names, two times, a design that no file names, a binary file, and
# paths with a colon, in a folder and in a file name, and with a non-ASCII
# name. The script runs from a folder below the root, with a changed and an
# untracked file in the working tree, which it must not read, and with a
# person's colours and grep settings. Then a git whose grep fails, a wrong
# call, a ref that is no commit, a ref of another branch, and a ref with no
# commit after it.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
# A person's colours and grep settings must not reach what the script reads
# from git; they go after any configuration the environment already gives git.
n=${GIT_CONFIG_COUNT:-0}
for pair in color.ui=always color.grep=always grep.lineNumber=true grep.column=true; do
  export "GIT_CONFIG_KEY_$n=${pair%%=*}" "GIT_CONFIG_VALUE_$n=${pair#*=}"
  n=$((n + 1))
done
export GIT_CONFIG_COUNT=$n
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
# A person's signing must not run here: its agent can be locked.
git -C "$repo" config commit.gpgsign false
git -C "$repo" config tag.gpgSign false
cd "$repo"

mkdir -p skills/a/scripts hooks tests/fixtures/a docs/plans docs/craft/specs
seq 2 >docs/craft/specs/2026-01-01-a-design.md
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
big Q 201 >tests/fixtures/a/lone.json
seq 2 >docs/plans/old-plan.md
seq 2 >docs/kept.md
echo 'see self.md, and self.md again' >docs/self.md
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
big Q 201 >tests/fixtures/b/x/twin.json
seq 3 >tests/b_eval.sh
commit 'feat(b): add the skill b'

printf '%s\n' 1 2 3 x y >skills/a/SKILL.md
# Six lines: no other file has them, so git can see the move below as one.
seq 6 >tests/a_test.sh
mkdir -p scenarios/a
seq 2 >scenarios/a/flow.md
big X 201 >tests/fixtures/a/three.json
seq 5 >rules.md
commit 'fix!: correct a'

echo 'and guide.md and c:d.md' >README.md
seq 2 >'docs/c:d.md'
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
git mv tests/a_test.sh skills/a/scripts/check.sh
commit 'refactor: shrink'

# The working tree: the script reads the commits, so none of this counts.
seq 50 >>skills/a/SKILL.md
big X 201 >tests/fixtures/a/five.json
echo 'see old-plan.md' >untracked.md

out=$(cd ./tests && bash "$growth" v1) || fail 'the script exits with 0' "$out"
check 'the first line' "Growth v1..HEAD at $(git rev-parse HEAD | cut -c1-7), 5 commits" "$(head -n 1 <<<"$out")"
check 'the net lines, by type and kind' \
  'type      commits      text   scripts     tests  fixtures scenarios      docs     other
feat            1         7         0         3         3         0         0         0
fix             1         3         0         4         0         2         0         0
refactor        1         0         1        -8         0         0         0         0
docs            1         0         0         0         0         0        11         1
other           1         0         0         0         0         0         0         1
total           5        10         1        -1         3         2        11         2' "$(part 'net lines')"
check 'the ten places, a fixture folder as one, and the rest' \
  '      +6  skills/a/scripts/check.sh
      +5  skills/b/SKILL.md
      +4  docs/a:b/colon.md
      +3  docs/new-plan.md
      +3  tests/fixtures/b/
      +2  docs/c:d.md
      +2  docs/named.md
      +2  rules.md
      +2  scenarios/a/flow.md
      +2  skills/b/side.md
and 5 more places with +5' "$(part 'the places')"
check 'the text of the skills: a README is no text, and rules.md is one' \
  'a                              8 ->      10  (+2)
b                            new ->      14
rules.md                       6 ->      10  (+4)
new skills 14, change of the old ones +6, removed 0' "$(part 'the text')"
check 'the copies: above 200 bytes, and the ones that came after the tag, with no old file that only got a twin' \
  'groups 3, extra files 5, bytes in them 1005; files that became a copy after v1: 4
after v1: 3 in tests/fixtures/b/
after v1: 1 in tests/fixtures/a/
     603 extra bytes, 4 equal files: tests/fixtures/a/four.json tests/fixtures/a/one.json tests/fixtures/a/three.json and 1 more
     201 extra bytes, 2 equal files: tests/fixtures/a/lone.json tests/fixtures/b/x/twin.json
     201 extra bytes, 2 equal files: tests/fixtures/b/x/copy.json tests/fixtures/b/y/copy.json' "$(part 'copies')"
check 'the documents with no name: one lost its name, one is new, one names itself, a name with a colon is found, and a design is kept' \
  'files 4, bytes 45; files that became one after v1: 2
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
  'groups 3, extra files 5, bytes in them 1005; files that became a copy after HEAD: 0' "$(part 'copies' | head -n 1)"

# A git grep that fails is an error, not a tree with no name in it. The stub
# leaves a file when it stops a grep, so the case fails when the script
# stops at another call.
mkdir "$tmp/bin"
cat >"$tmp/bin/git" <<STUB
#!/usr/bin/env bash
for a; do [ "\$a" != grep ] || { : >"$tmp/grep-stopped"; exit 128; }; done
exec "$(command -v git)" "\$@"
STUB
chmod +x "$tmp/bin/git"
code=0
out=$(PATH="$tmp/bin:$PATH" bash "$growth" HEAD 2>&1) || code=$?
if [ "$code" -eq 0 ] || [ ! -e "$tmp/grep-stopped" ]; then
  fail 'a failure of git grep does not fail the script' "exit $code: $out"
fi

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
# A ref that HEAD does not hold gives no one window.
git branch side v1
git checkout -q side
seq 1 >side.txt
commit 'chore: side'
git checkout -q main
code=0
err=$(bash "$growth" side 2>&1) || code=$?
check 'a ref of another branch' '2 growth.sh: side is no ancestor of HEAD' "$code $err"

echo "release_growth_test: ok"
