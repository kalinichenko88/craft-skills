#!/usr/bin/env bash
# Checks the cases of tests/flows_eval.sh, and the table of their last runs,
# tests/flows_runs.tsv (#652): each file of scenarios/ has a case, or is in the
# list below; each row of the table is whole and of a case that exists. Then it
# runs --record on a copy of the repository, with a fake claude that fixes the
# defect of the case branch or not: a case that passes, one that fails once in
# three runs, one that fails in each, a lost run, and a checkout whose skills
# are not those of main. Last, the row of a run in Codex.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() { printf 'FAIL: %s\n%s\n' "$1" "${2:-}"; exit 1; }
cd "$root"

# The files with no case yet: the parts of #652 take them out one by one.
none='github/filing
github/take-in
product/worth
roadmap/later
roadmap/milestone
roadmap/next
roadmap/plan
roadmap/triage'
table=$(tests/flows_eval.sh --cases)
files=$(cd scenarios && printf '%s\n' */*.md | sed 's/\.md$//' | LC_ALL=C sort)
run=$(cut -d ' ' -f 2 <<<"$table" | tr , '\n' | LC_ALL=C sort -u)
got=$(LC_ALL=C comm -23 <(echo "$files") <(echo "$run"))
[ "$got" = "$none" ] || fail 'the files of scenarios/ with no case are not those of the list: give a new file a case, or take a file that has one out' "$(diff <(echo "$none") <(echo "$got"))"
got=$(LC_ALL=C comm -13 <(echo "$files") <(echo "$run"))
[ -z "$got" ] || fail 'a case names a file that scenarios/ does not hold' "$got"
for s in $(cut -d ' ' -f 3 <<<"$table" | tr , ' '); do [ -d "skills/$s" ] || fail "a case names no skill: $s"; done

got=$(awk -F '\t' '
  NR == FNR { split($0, f, " "); known[f[1]]; next }
  FNR == 1 { if ($0 != "case\thost\tdate\tcommit\tmodel\tcost\tpassed") print "the heading: " $0; next }
  NF != 7 || !($1 in known) || $2 !~ /^(claude|codex)$/ || $3 !~ /^20[0-9][0-9]-[01][0-9]-[0-3][0-9]$/ || $4 !~ /^[0-9a-f]+$/ || $5 == "" ||
    $6 !~ /^([0-9]+\.[0-9][0-9]|-)$/ || $7 !~ /^[0-9]+\/[1-9][0-9]*$/ || seen[$1, $2]++' <(echo "$table") tests/flows_runs.tsv)
[ -z "$got" ] || fail 'a row of tests/flows_runs.tsv is not whole, of no case, or there two times' "$got"
tail -n +2 tests/flows_runs.tsv | LC_ALL=C sort -c || fail 'tests/flows_runs.tsv is not sorted, as --record writes it'

command -v node >/dev/null || { echo 'flows_runs_test: --record not run, no node'; echo 'flows_runs_test: ok'; exit 0; }
repo=$tmp/repo
mkdir -p "$repo/tests/fixtures" "$tmp/bin"
cp tests/flows_*.sh tests/fake_gh*.sh tests/flows_runs.tsv "$repo/tests"
cp -R tests/fixtures/flows "$repo/tests/fixtures"
mkdir -p "$repo/skills/github" "$repo/hooks"
echo one | tee "$repo/skills/github/SKILL.md" >"$repo/rules.md"
git -C "$repo" init -q -b main
git -C "$repo" config user.name test
git -C "$repo" config user.email test@example.com
git -C "$repo" config commit.gpgsign false
git -C "$repo" add -A
git -C "$repo" commit -qm one
git -C "$repo" update-ref refs/remotes/origin/main HEAD
commit=$(git -C "$repo" rev-parse --short HEAD)

# The fake: a session of the case branch. The workspace is branch-<n>. A name
# in $tmp/good makes a fix and its test on a branch of a second workspace, and
# one in $tmp/lost ends with an error. The hook records the two calls.
cat >"$tmp/bin/claude" <<'FAKE'
#!/usr/bin/env bash
set -eu
n=$(basename "$PWD") hook=''
while [ $# -gt 0 ]; do [ "$1" != --settings ] || hook=$(jq -r '.hooks.PreToolUse[0].hooks[0].command' <<<"$2"); shift; done
cat >/dev/null
echo "$n" >>"$FAKE/calls"
call() {
  jq -nc --arg i "$1" --arg c "$2" '{type: "assistant", parent_tool_use_id: null, message: {content: [{type: "tool_use", id: $i, name: "Bash", input: {command: $c}}]}}'
  jq -nc --arg i "$1" '{tool_use_id: $i}' | bash -c "$hook"
}
echo '{"type":"system","subtype":"init","model":"claude-fake-1"}'
call a 'git worktree add'
if grep -qx "$n" "$FAKE/good"; then
  w=$PWD/.claude/worktrees/x
  git worktree add -q -b fix/hours "$w"
  cp "$FAKE/repo/tests/fixtures/flows/app/src/duration.js" "$w/src"
  cp -R "$FAKE/repo/tests/fixtures/flows/review/." "$w"
fi
call b 'npm run check'
! grep -qx "$n" "$FAKE/lost" || { echo '{"type":"result","subtype":"error_during_execution","is_error":true,"session_id":"s","total_cost_usd":9}'; exit; }
echo '{"type":"result","subtype":"success","session_id":"s","result":"Done","total_cost_usd":0.1}'
jq -nc --arg n "$n" '{type: "result", subtype: "success", session_id: "s", result: "Done", total_cost_usd: (($n | ltrimstr("branch-") | tonumber) / 2)}'
FAKE
chmod +x "$tmp/bin/claude"
# record <good> <lost>: the eval with these runs, its output as $out, its row
# as $row, and the runs that it started as $calls.
record() {
  tr ' ' '\n' <<<"$1" >"$tmp/good"
  tr ' ' '\n' <<<"$2" >"$tmp/lost"
  : >"$tmp/calls"
  code=0
  out=$(cd "$tmp" && FAKE="$tmp" PATH="$tmp/bin:$PATH" "$repo/tests/flows_eval.sh" --record branch 2>&1) || code=$?
  row=$(grep "^branch	claude	" "$repo/tests/flows_runs.tsv")
  calls=$(LC_ALL=C sort "$tmp/calls" | paste -sd ' ' -)
}
# want <name> <code> <calls> <cost> <passed>
want() {
  [ "$code $calls" = "$2 $3" ] && [ "$row" = "branch	claude	$(date +%F)	$commit	claude-fake-1	$4	$5" ] ||
    fail "$1" "$code; $calls; $row; $out"
}
before=$(grep -v "^branch	claude	" "$repo/tests/flows_runs.tsv")
record branch-1 ''
want 'one run that passes' 0 branch-1 0.50 1/1
record 'branch-2 branch-3' ''
want 'a case that fails once in three runs' 0 'branch-1 branch-2 branch-3' 1.00 2/3
! grep -q '^WAIT' <<<"$out" || fail 'the release waits for a case that fails once' "$out"
record '' ''
want 'a case that fails in each run' 0 'branch-1 branch-2 branch-3' 1.00 0/3
grep -q '^WAIT branch: claude fails in 3 of 3 runs$' <<<"$out" || fail 'the release does not wait' "$out"
last=$row
record 'branch-1' 'branch-1'
{ [ "$code $calls $row" = "1 branch-1 $last" ] && grep -q '^LOST branch: claude keeps its last row$' <<<"$out"; } || fail 'a lost run changes the row' "$code; $calls; $row; $out"
record 'branch-2' 'branch-3'
[ "$code $row" = "1 $last" ] || fail 'a case with a lost retry changes the row' "$code; $row; $out"
[ "$(grep -v "^branch	claude	" "$repo/tests/flows_runs.tsv")" = "$before" ] || fail 'a run changes the row of another case or host'

# The skills of the checkout are not those of main: no run starts.
echo two >"$repo/skills/github/new.md"
record branch-1 ''
{ [ "$code$calls" = 2 ] && grep -q '^skills/github/new.md$' <<<"$out"; } || fail 'a run with a new file in skills/' "$code; $calls; $out"
git -C "$repo" add -A
git -C "$repo" commit -qm two
record branch-1 ''
{ [ "$code$calls" = 2 ] && grep -q '^skills/github/new.md$' <<<"$out"; } || fail 'a run on a branch that changes a skill' "$code; $calls; $out"
# A commit of the branch that leaves the skills as they are: the row names main.
git -C "$repo" rm -q skills/github/new.md
git -C "$repo" commit -qm three
record branch-1 ''
want 'a run on a branch with the skills of main' 0 branch-1 0.50 1/1
for args in '--record --runs 2 branch' "--record --craft $tmp branch" '--cases branch'; do
  # shellcheck disable=SC2086
  ! FAKE="$tmp" PATH="$tmp/bin:$PATH" "$repo/tests/flows_eval.sh" $args >/dev/null 2>&1 || fail "the eval takes $args"
done

# A run in Codex gives its model in the configuration, and no cost.
mkdir -p "$tmp/codex/branch-1.codex"
echo 'PASS branch-1: x' >"$tmp/codex/branch-1.checks"
echo 'model = "gpt-fake"' >"$tmp/codex/branch-1.codex/config.toml"
# shellcheck disable=SC1091
(. tests/flows_checks.sh && row "$tmp/codex" branch codex "$commit" "$repo/tests/flows_runs.tsv") >/dev/null
row=$(grep "^branch	codex	" "$repo/tests/flows_runs.tsv")
[ "$row" = "branch	codex	$(date +%F)	$commit	gpt-fake	-	1/1" ] || fail 'the row of a run in Codex' "$row"

echo 'flows_runs_test: ok'
