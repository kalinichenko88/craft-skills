#!/usr/bin/env bash
# Runs the Makefile's test target on test scripts it writes, each with the
# harness of the real ones: set -eu, an EXIT trap and check. Under bash 3.2 a
# script that set -u stops exits 0 when it has an EXIT trap, so make test must
# fail a script that does not print its ok line. Then checks that make check
# runs invariants.sh, and that its target fails on a broken invariant; that
# make check runs the scenarios target, which fails on each kind of fault in
# the shape of a scenario file; and that it runs the versions target, which
# fails when the three version fields of the manifests differ.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fail() { printf 'FAIL: %s\n%s\n' "$1" "$2"; exit 1; }

# script <name> <check call> [after]: tests/<name>_test.sh, which makes one
# check, prints its ok line, then runs after.
mkdir "$tmp/tests"
script() {
  cat >"$tmp/tests/$1_test.sh" <<'EOF'
#!/usr/bin/env bash
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() { printf 'FAIL: %s\n' "$1"; exit 1; }
check() { [ "$2" = "$3" ] || fail "$1"; }
EOF
  printf '%s\necho %s\n%s\n' "$2" "'$1_test: ok'" "${3:-}" >>"$tmp/tests/$1_test.sh"
  chmod +x "$tmp/tests/$1_test.sh"
}
script pass "check 'same' 'a' 'a'"
script differ "check 'differ' 'a' 'b'"
# No space between the last two strings gives check two arguments: $3 is unbound.
script unbound "check 'name' 'want''got'"
# Bash 5 exits 1 on the unbound variable above. This script exits 0 before its
# ok line on any bash, as bash 3.2 does above.
script early "check 'same' 'a' 'a'; exit 0"
script late "check 'same' 'a' 'a'" 'exit 3'
script after "check 'same' 'a' 'a'" "echo 'FAIL: later'"
script note "check 'same' 'a' 'a'; echo 'note_test: one check not run'"

run() { make -s -C "$tmp" -f "$root/Makefile" test TESTS="$1" >"$tmp/out" 2>&1; }
run pass || fail 'make test fails a test that passes' "$(cat "$tmp/out")"
run note || fail 'make test fails a test that prints a note before its ok line' "$(cat "$tmp/out")"
run differ && fail 'make test passes a test whose check fails' "$(cat "$tmp/out")"
run unbound && fail 'make test passes a test that an unbound variable stops' "$(cat "$tmp/out")"
run early && fail 'make test passes a test that exits 0 before its ok line' "$(cat "$tmp/out")"
run late && fail 'make test passes a test that exits 3 after its ok line' "$(cat "$tmp/out")"
run after && fail 'make test passes a test whose ok line is not its last' "$(cat "$tmp/out")"
run 'unbound pass' && fail 'make test passes when an earlier test stops' "$(cat "$tmp/out")"

# make check runs invariants.sh on this repository: without it, #129 broke I-8
# of docs/ARCHITECTURE.md and CI passed (#134).
make -n -s -C "$root" check >"$tmp/out" 2>&1 || fail 'make -n check fails' "$(cat "$tmp/out")"
grep -qx 'bash skills/architecture/scripts/invariants.sh' "$tmp/out" ||
  fail 'make check does not run invariants.sh' "$(cat "$tmp/out")"
# make -n prints a recipe without its - prefix, so the line above passes a
# recipe that ignores the exit code. The target must fail on a broken
# invariant: here a grep that finds a line of a file that the test writes,
# since a size check fails nothing (#520). A script that stops before its check fails too,
# so the output must hold the FAIL.
inv=$tmp/inv
mkdir -p "$inv/skills/architecture/scripts" "$inv/skills/debt/scripts" "$inv/docs"
cp "$root/skills/architecture/scripts/"* "$inv/skills/architecture/scripts/"
cp "$root/skills/debt/scripts/data.ere" "$inv/skills/debt/scripts/"
printf 'set -o pipefail\n' >"$inv/skills/hit.sh"
# shellcheck disable=SC2016 # Markdown backticks, not shell
printf '%s\n' '- **I-1.** No script sets pipefail.' '  Check: grep `pipefail` in `skills/`.' >"$inv/docs/ARCHITECTURE.md"
git -C "$inv" init -q
make -s -C "$inv" -f "$root/Makefile" invariants >"$tmp/out" 2>&1 &&
  fail 'make invariants passes a broken invariant' "$(cat "$tmp/out")"
grep -qx 'I-1 FAIL' "$tmp/out" || fail 'make invariants stops before its check' "$(cat "$tmp/out")"

# make check checks the shape of each scenario file that scenarios/README.md
# gives, and no host word (#244). make check runs it on scenarios/ in lint;
# here it fails on a copy with a file of each kind of fault in another skill's
# folder, before or after github/take-in.md.
want=$(make -n -s -C "$root" scenarios 2>&1) || fail 'make -n scenarios fails' "$want"
got=$(make -n -s -C "$root" check 2>&1) || fail 'make -n check fails' "$got"
[[ $got == *"$want"* ]] || fail 'make check does not run the scenarios target' "$got"
sc=$tmp/sc
# shape <file> <line>...: make scenarios on take-in.md and scenarios/<file> of <line>s.
shape() {
  rm -rf "$sc"
  mkdir -p "$sc/scenarios/github" "$sc/scenarios/$(dirname "$1")"
  cp "$root/scenarios/github/take-in.md" "$sc/scenarios/github/"
  printf '%s\n' "${@:2}" >"$sc/scenarios/$1"
  make -s -C "$sc" -f "$root/Makefile" scenarios >"$tmp/out" 2>&1
}
# fails <fault> <want> <file> <line>...: shape fails, and its output holds <want>.
fails() {
  shape "${@:3}" && fail "make scenarios passes $1" "$(cat "$tmp/out")"
  grep -qF -- "$2" "$tmp/out" || fail "make scenarios does not name $1" "$(cat "$tmp/out")"
}
# well <name> <item> [when]: a scenario in the shape, with <item> under Then.
well() { printf '%s\n' "## $1" 'Given:' '- task #91 is open' "${3:-When: the person writes \"#91\"}" 'Then:' "- $2" 'Never:' '- #91 closes'; }
shape x/z.md "$(well 'A new task' 'the run goes through a ghost' 'When: the run meets a high branch')" ||
  fail 'make scenarios fails on a scenario in the shape' "$(cat "$tmp/out")"
# shellcheck disable=SC2016 # Markdown backticks, not shell
for w in 'a subagent reads #91' 'the run calls gh issue view' 'the run calls `gh`' 'the run calls gh' 'the run calls /code-review' 'Claude Code asks' 'Codex asks'; do
  fails "a host word in: $w" "$w" x/z.md "$(well 'A new task' "$w")"
done
fails 'gh at the start of a line' 'gh issue view 91' x/z.md "$(well 'A new task' 'the run calls')" 'gh issue view 91'
fails 'a name that a scenario of another skill has' '## A free task' x/z.md "$(well 'A free task' '#91 is assigned to the person')"
fails 'a When of neither the person nor the run' 'When: the tracker answers' x/z.md \
  "$(well 'A new task' 'b' 'When: the tracker answers with an error')"
fails 'Never before Then, in a scenario before another' 'x/z.md:1: the labels' x/z.md \
  '## A new task' 'Given:' '- a' 'When: the person writes "#91"' 'Never:' '- b' 'Then:' '- c' "$(well 'Another task' 'd')"
fails 'two Whens' 'x/z.md:1: the labels' x/z.md \
  '## A new task' 'Given:' '- a' 'When: the person writes "#91"' 'When: the run meets #91' 'Then:' '- b' 'Never:' '- c'
fails 'no Never in the last scenario of a file before another' 'a/a.md:1: the labels' a/a.md \
  '## A new task' 'Given:' '- a' 'When: the person writes "#91"' 'Then:' '- b'
# An item builds on another scenario by its heading (#298). The copy of
# take-in.md holds both forms on one line, and the heading A task in progress
# for the person, with no branch.
shape x/z.md "$(well 'A new task' $'the outcomes of A task in progress for the person,\n  with no branch hold')" ||
  fail 'make scenarios fails on a reference to a heading on two lines' "$(cat "$tmp/out")"
fails 'the outcomes of a heading that does not exist' 'x/z.md:6: no scenario has the name A missing task' x/z.md \
  "$(well 'A new task' 'the outcomes of A missing task hold for #91')"
fails 'as in a heading that does not exist, on two lines' 'x/z.md:6: no scenario has the name A missing task' x/z.md \
  "$(well 'A new task' $'a branch for #91 exists, as in A\n  missing task')"

# make check runs the versions target, which fails unless the Claude manifest,
# its marketplace entry and the Codex manifest carry one version: ZCode offers
# no update when the entry's version does not grow (#464).
want=$(make -n -s -C "$root" versions 2>&1) || fail 'make -n versions fails' "$want"
[[ $got == *"$want"* ]] || fail 'make check does not run the versions target' "$got"
ver=$tmp/ver
field() { [ -z "$1" ] || printf ', "version": "%s"' "$1"; }
# versions <claude> <entry> <codex>: make versions on manifests with these
# versions, an empty one with no version field.
versions() {
  rm -rf "$ver"
  mkdir -p "$ver/.claude-plugin" "$ver/.codex-plugin"
  printf '{"name": "craft"%s}\n' "$(field "$1")" >"$ver/.claude-plugin/plugin.json"
  printf '{"plugins": [{"name": "craft"%s}]}\n' "$(field "$2")" >"$ver/.claude-plugin/marketplace.json"
  printf '{"name": "craft"%s}\n' "$(field "$3")" >"$ver/.codex-plugin/plugin.json"
  make -s -C "$ver" -f "$root/Makefile" versions >"$tmp/out" 2>&1
}
versions 2.5.1 2.5.1 2.5.1 || fail 'make versions fails on one version' "$(cat "$tmp/out")"
for v in ',,2.5.1' ',,' '2.5.1,2.5.0,2.5.1' '2.5.1,2.5.1,2.5.0'; do
  IFS=, read -r a b c <<<"$v"
  versions "$a" "$b" "$c" && fail "make versions passes the versions $v" "$(cat "$tmp/out")"
done
echo 'makefile_test: ok'
