#!/usr/bin/env bash
# Checks the cases of tests/flows_eval.sh, and the table of their last runs,
# tests/flows_runs.tsv (#652): each file of scenarios/ has a case, or is in the
# list below; each row of the table is whole and of a case that exists. Then it
# runs --record on a copy of the repository, with a fake claude and a fake codex
# that fix the defect of the case branch or not: a case that passes, one that
# fails once in three runs, one that fails in each, lost runs, a checkout whose
# rules are not those of main, and a run in Codex.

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
mkdir -p "$repo/tests/fixtures" "$tmp/bin" "$tmp/home"
cp tests/flows_*.sh tests/fake_gh*.sh tests/flows_runs.tsv "$repo/tests"
cp -R tests/fixtures/flows "$repo/tests/fixtures"
mkdir -p "$repo/skills/review-loop"
cp -R skills/review-loop/scripts "$repo/skills/review-loop"
echo one >"$repo/rules.md"
git -C "$repo" init -q -b main
git -C "$repo" config user.name test
git -C "$repo" config user.email test@example.com
git -C "$repo" config commit.gpgsign false
git -C "$repo" add -A
git -C "$repo" commit -qm one
git -C "$repo" update-ref refs/remotes/origin/main HEAD
commit=$(git -C "$repo" rev-parse --short HEAD)

# The fake claude and codex: a session in the workspace <case>-<n>. A name in
# $FAKE/good makes the fix of the case branch and its test on a branch of a
# second workspace, and one in $FAKE/lost ends with an error. The hook records
# the two calls. A session writes the rules.md of the craft that it loads to
# $FAKE/rules, and the table as it is when it starts to $FAKE/<case>-<n>.tsv.
cat >"$tmp/bin/claude" <<'FAKE'
#!/usr/bin/env bash
set -eu
host=$(basename "$0") n=$(basename "$PWD") hook='' craft=''
if [ "$host" = codex ]; then
  [ "$1 $2" != 'plugin marketplace' ] || { cat "$4/rules.md" >"$FAKE/rules"; exit 0; }
  [ "$1" = exec ] || exit 0
  hook=$(jq -r '.hooks.PreToolUse[0].hooks[0].command' "$CODEX_HOME/hooks.json")
else
  while [ $# -gt 0 ]; do
    case $1 in --settings) hook=$(jq -r '.hooks.PreToolUse[0].hooks[0].command' <<<"$2") ;; --plugin-dir) craft=$2 ;; esac
    shift
  done
  cat "$craft/rules.md" >"$FAKE/rules"
fi
cat >/dev/null
echo "$n" >>"$FAKE/calls"
cp "$FAKE/repo/tests/flows_runs.tsv" "$FAKE/$n.tsv"
call() {
  [ "$host" = codex ] || jq -nc --arg i "$1" --arg c "$2" '{type: "assistant", parent_tool_use_id: null, message: {content: [{type: "tool_use", id: $i, name: "Bash", input: {command: $c}}]}}'
  jq -nc --arg i "$1" --arg c "$2" '{hook_event_name: "PreToolUse", tool_use_id: $i, tool_name: "Bash", tool_input: {command: $c}}' | bash -c "$hook" >/dev/null
}
[ "$host" = codex ] || echo '{"type":"system","subtype":"init","model":"claude-fake-1"}'
call a 'git worktree add'
if grep -qx "$n" "$FAKE/good"; then
  w=$PWD/.claude/worktrees/x
  git worktree add -q -b fix/hours "$w"
  cp "$FAKE/repo/tests/fixtures/flows/app/src/duration.js" "$w/src"
  cp -R "$FAKE/repo/tests/fixtures/flows/review/." "$w"
fi
call b 'npm run check'
if [ "$host" = codex ]; then
  printf '%s\n' '{"type":"thread.started","thread_id":"s"}' '{"type":"turn.completed"}'
  exit 0
fi
! grep -qx "$n" "$FAKE/lost" || { echo '{"type":"result","subtype":"error_during_execution","is_error":true,"session_id":"s","total_cost_usd":9}'; exit; }
echo '{"type":"result","subtype":"success","session_id":"s","result":"Done","total_cost_usd":0.1}'
jq -nc --arg n "${n#*-}" '{type: "result", subtype: "success", session_id: "s", result: "Done", total_cost_usd: (($n | tonumber) / 2)}'
FAKE
chmod +x "$tmp/bin/claude"
ln -s claude "$tmp/bin/codex"
echo '{}' >"$tmp/home/auth.json"
table() { grep "^$1	$2	" "$repo/tests/flows_runs.tsv"; }
# record <good> <lost> <arguments>...: the eval with these runs, its output as
# $out, the row of branch on the host as $row, and the runs that it started as
# $calls.
record() {
  tr ' ' '\n' <<<"$1" >"$tmp/good"
  tr ' ' '\n' <<<"$2" >"$tmp/lost"
  shift 2
  : >"$tmp/calls"
  code=0
  out=$(cd "$tmp" && FAKE="$tmp" CODEX_HOME="$tmp/home" PATH="$tmp/bin:$PATH" "$repo/tests/flows_eval.sh" --record "$@" 2>&1) || code=$?
  row=$(table branch "$([[ " $* " == *' --codex '* ]] && echo codex || echo claude)")
  calls=$(LC_ALL=C sort "$tmp/calls" | paste -sd ' ' -)
}
# want <name> <code> <calls> <cost> <passed>
want() {
  [ "$code $calls" = "$2 $3" ] && [ "$row" = "branch	claude	$(date +%F)	$commit	claude-fake-1	$4	$5" ] ||
    fail "$1" "$code; $calls; $row; $out"
}
before=$(grep -v "^branch	" "$repo/tests/flows_runs.tsv")
record branch-1 '' branch
want 'one run that passes' 0 branch-1 0.50 1/1
last=$row
record branch-1 branch-1 branch
{ [ "$code $calls $row" = "1 branch-1 $last" ] && grep -q '^LOST branch: claude: a run broke off, 0 passed and 0 failed$' <<<"$out"; } || fail 'a lost run changes the row' "$code; $calls; $row; $out"
record branch-2 'branch-2 branch-3' branch
{ [ "$code" = 1 ] && [[ $row == *'	0.50	0/1' ]] && grep -q '^LOST branch: claude: a run broke off, 0 passed and 1 failed$' <<<"$out"; } || fail 'a failed run next to two lost ones' "$code; $row; $out"
record 'branch-2 branch-3' '' branch
want 'a case that fails once in three runs' 0 'branch-1 branch-2 branch-3' 1.00 2/3
! grep -q '^WAIT' <<<"$out" || fail 'the release waits for a case that fails once' "$out"
[[ $(grep '^branch	claude' "$tmp/branch-2.tsv") == *'	0/1' ]] || fail 'the first failure is on no record when its two more runs start' "$(cat "$tmp/branch-2.tsv")"
# Two runs that failed decide, and a lost third one does not hide them.
record '' branch-3 branch
{ [ "$code" = 1 ] && [[ $row == *'	0.75	0/2' ]] && grep -q '^WAIT branch: claude fails in 2 of 2 runs$' <<<"$out"; } || fail 'a lost run hides two that failed' "$code; $row; $out"
# The text is that of main, whatever the checkout holds, also on a branch.
echo three >"$repo/rules.md"
git -C "$repo" commit -qam three
echo four >"$repo/rules.md"
record '' '' branch
want 'a case that fails in each run' 0 'branch-1 branch-2 branch-3' 1.00 0/3
grep -q '^WAIT branch: claude fails in 3 of 3 runs$' <<<"$out" || fail 'the release does not wait' "$out"
[ "$(cat "$tmp/rules")" = one ] || fail 'a run reads another text than that of its commit' "$(cat "$tmp/rules")"
[ "$(grep -v "^branch	" "$repo/tests/flows_runs.tsv")" = "$before" ] || fail 'a run changes the row of another case'
tail -n +2 "$repo/tests/flows_runs.tsv" | LC_ALL=C sort -c || fail 'a run leaves the table with no order'
last=$row

echo none >"$tmp/rules"
record branch-1 '' --codex branch
[ "$code $calls $(cat "$tmp/rules") $row" = "0 branch-1 one branch	codex	$(date +%F)	$commit	gpt-6.2-astra	-	1/1" ] || fail 'the row of a run in Codex' "$code; $calls; $row; $out"
[ "$(table branch claude)" = "$last" ] || fail 'a run in Codex changes the row of Claude Code'

# The rows of the first five cases are there when the sixth one starts.
record branch-1 'commit-1 shared-1 cut-1 resume-1 small-1' commit shared cut resume branch small
{ [ "$row" != "$last" ] && grep -qxF "$row" "$tmp/small-1.tsv"; } || fail 'the row of a case waits for the cases after the fifth' "$row; $out"

for args in '--runs 2 branch' "--craft $tmp branch" "--beside $tmp branch" '--max 5 branch'; do
  # shellcheck disable=SC2086
  record branch-1 '' $args
  [ "$code$calls" = 2 ] || fail "the eval takes --record $args" "$code; $calls; $out"
done

echo 'flows_runs_test: ok'
