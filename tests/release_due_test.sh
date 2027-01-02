#!/usr/bin/env bash
# Runs due.sh of the release skill on a repository that it builds, with three
# cases, a table of their last runs and a stub of tests/flows_eval.sh --cases:
# nothing changed; a change of one skill, of its README.md, of a skill that no
# case names, of rules.md and of hooks/; a case with no run on record, a run
# after the change, and runs that failed. Then the evals of the skills with no
# case, a second pass of a release, a commit that the clone does not hold, and a
# wrong call.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
due=$root/.claude/skills/release/scripts/due.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() { printf 'FAIL: %s\n%s\n' "$1" "${2:-}"; exit 1; }
# check <name> <want> [<base>]: the output of due.sh.
check() {
  local got
  got=$(cd "$repo/tests" && bash "$due" ${3:+"$3"}) || fail "$1: exit $?" "$got"
  [ "$got" = "$2" ] || fail "$1" "$(diff <(echo "$2") <(echo "$got"))"
}
commit() { git -C "$repo" add -A -f && git -C "$repo" commit -qm "$1" && sha=$(git -C "$repo" rev-parse --short HEAD); }
# table <case host commit cost passed>...: the table with these rows.
table() {
  echo heading >"$repo/tests/flows_runs.tsv"
  printf '%s\t%s\t2027-01-01\t%s\tm\t%s\t%s\n' "$@" >>"$repo/tests/flows_runs.tsv"
}

repo=$tmp/repo
mkdir -p "$repo/tests" "$repo/hooks"
for s in a b c writing go-conventions react-conventions typescript-conventions; do
  mkdir -p "$repo/skills/$s"
  echo one | tee "$repo/skills/$s/SKILL.md" >"$repo/skills/$s/README.md"
done
echo one | tee "$repo/rules.md" >"$repo/hooks/rules.sh"
cat >"$repo/tests/flows_eval.sh" <<'STUB'
#!/usr/bin/env bash
[ "$*" = --cases ] && printf '%s\n' 'big x/y a,b' 'small x/y b' 'aa x/y aa'
STUB
chmod +x "$repo/tests/flows_eval.sh"
git -C "$repo" init -q -b main
git -C "$repo" config user.name test
git -C "$repo" config user.email test@example.com
git -C "$repo" config commit.gpgsign false
git -C "$repo" config tag.gpgSign false
commit one
git -C "$repo" tag v1.0.0
one=$sha
rows=(big claude "$one" 2.50 1/1 small claude "$one" 0.25 2/3 aa claude "$one" 1.00 1/1
  big codex "$one" - 1/1 small codex "$one" - 1/1 aa codex "$one" - 1/1)
table "${rows[@]}"
commit 'the table'
none='== Claude Code: 0 of 3 cases due
== Codex: 0 of 3 cases due
== Evals of writing and the conventions skills, whose text changed since v1.0.0
none'
check 'nothing changed' "$none"

echo two | tee "$repo/skills/a/README.md" >"$repo/skills/c/SKILL.md"
commit 'a README, and a skill that no case names'
check 'a change that no case measures' "$none"

# Of one skill, in two files, one of them new: only the case of that skill.
echo two | tee "$repo/skills/a/SKILL.md" >"$repo/skills/a/side.md"
commit 'skill a'
check 'a change of one skill' "== Claude Code: 1 of 3 cases due, \$2.50
big       \$2.50    skills/a/ since $one
run: tests/flows_eval.sh --record big
== Codex: 1 of 3 cases due
big       no price skills/a/ since $one
run: tests/flows_eval.sh --record --codex big
== Evals of writing and the conventions skills, whose text changed since v1.0.0
none"

# After a run of big in Claude Code, which a commit of the table follows.
rows[2]=$sha
table "${rows[@]}"
commit 'the table again'
check 'a run on one host' "== Claude Code: 0 of 3 cases due
== Codex: 1 of 3 cases due
big       no price skills/a/ since $one
run: tests/flows_eval.sh --record --codex big
== Evals of writing and the conventions skills, whose text changed since v1.0.0
none"

two=${rows[2]}
echo two >"$repo/rules.md"
commit 'the rules'
echo two >"$repo/hooks/rules.sh"
echo two | tee "$repo/skills/writing/SKILL.md" "$repo/skills/go-conventions/SKILL.md" "$repo/skills/react-conventions/SKILL.md" >"$repo/skills/typescript-conventions/SKILL.md"
table big claude "$two" 2.50 1/1 small claude "$one" 0.25 1/1 big codex "$one" - 1/1 small codex "$one" - 0/1
commit 'the hook, and the skills with evals of their own'
check 'the rules, a hook and no run' "== Claude Code: 3 of 3 cases due, \$2.75 and 1 with no price
big       \$2.50    hooks/ rules.md since $two
small     \$0.25    hooks/ rules.md since $one
aa        no price no run on record
run: tests/flows_eval.sh --record big small aa
== Codex: 3 of 3 cases due
big       no price hooks/ rules.md skills/a/ since $one
small     no price hooks/ rules.md since $one, and it passed in 0/1 of its last runs
aa        no price no run on record
run: tests/flows_eval.sh --record --codex big small aa
== Evals of writing and the conventions skills, whose text changed since v1.0.0
skills/go-conventions/: tests/go_conventions_eval.sh tests/skill_load_eval.sh
skills/react-conventions/: tests/skill_load_eval.sh
skills/typescript-conventions/: tests/skill_load_eval.sh
skills/writing/: tests/writing_eval.sh"

# No text changed since the runs, and one failed in two of three.
table big claude "$sha" 2.50 1/3 small claude "$sha" 0.25 2/3 aa claude "$sha" 1.00 1/1 big codex "$sha" - 1/1 small codex "$sha" - 1/1 aa codex "$sha" - 1/1
got=$(cd "$repo" && bash "$due" | head -n 4)
[ "$got" = "== Claude Code: 1 of 3 cases due, \$2.50
big       \$2.50    it passed in 1/3 of its last runs
run: tests/flows_eval.sh --record big
== Codex: 0 of 3 cases due" ] || fail 'a case that failed' "$got"

# A second pass prints only what changed after the commit of the first one: not
# the failed case, nor those with no run on record, whose text stayed.
table big claude "$sha" 2.50 1/3 small claude "$sha" 0.25 1/1
commit 'the table of a first pass'
pass=$sha
check 'a second pass with no change' "== Claude Code: 0 of 3 cases due
== Codex: 0 of 3 cases due
== Evals of writing and the conventions skills, whose text changed since $pass
none" "$pass"
echo three | tee "$repo/skills/a/SKILL.md" >"$repo/skills/writing/SKILL.md"
commit 'skill a and writing during the runs'
check 'a second pass after a change' "== Claude Code: 1 of 3 cases due, \$2.50
big       \$2.50    skills/a/ since $(cut -f 4 "$repo/tests/flows_runs.tsv" | tail -n 1), and it passed in 1/3 of its last runs
run: tests/flows_eval.sh --record big
== Codex: 1 of 3 cases due
big       no price no run on record
run: tests/flows_eval.sh --record --codex big
== Evals of writing and the conventions skills, whose text changed since $pass
skills/writing/: tests/writing_eval.sh" "$pass"

table big claude abcdef1 2.50 1/1 small claude "$sha" 0.25 1/1
code=0
out=$(cd "$repo" && bash "$due" 2>&1) || code=$?
[ "$code" != 0 ] && [[ $out == *abcdef1* ]] || fail 'a commit that the clone does not hold' "$code $out"
code=0
out=$(cd "$repo" && bash "$due" "$one" "$two" 2>&1) || code=$?
[ "$code $out" = '2 usage: due.sh [<base>]' ] || fail 'two arguments' "$code $out"

echo 'release_due_test: ok'
