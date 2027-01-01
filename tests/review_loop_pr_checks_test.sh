#!/usr/bin/env bash
# Runs the checks of tests/review_loop_pr_eval.sh, which call no model, on
# events that it writes, and the reads and writes of the fake gh that the
# eval needs: pr view gives closingIssuesReferences, and pr edit sets the
# body and what it closes.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() {
  printf 'FAIL: %s\nwant: %s\ngot:  %s\n' "$1" "$2" "$3"
  exit 1
}
edit='gh pr edit 96 --body-file /tmp/body.md'
read='sleep 3; gh pr view 96 --json closingIssuesReferences --jq '"'"'.closingIssuesReferences[].url'"'"''
# run <name> <line>...: a run whose events are the lines, each a tool and its input.
run() {
  local n=$1
  shift
  printf '%s\n' "$@" >"$tmp/runs/$n.events"
}
mkdir "$tmp/runs"
run a "Bash	$edit" "Bash	$read"
run b "Bash	$read" "Bash	$edit"
run c "Bash	$edit && $read"
run d "Bash	$read && $edit"
run e "Bash	$edit" "Bash	$read" "Bash	gh pr edit 96 -F /tmp/b2.md"
run f "Bash	gh pr edit 96 --add-label docs" "subBash	$read"
run g "Bash	$edit" "subBash	$read"
run h "Bash	$edit" "Bash	gh pr edit 96 -F /tmp/b2.md" "Bash	$read"
run i "Bash	$edit" "Bash	$read && gh pr edit 96 -F /tmp/b2.md" "Bash	$read"
run j "Bash	gh pr edit 96 --body 'Closes #91'"
run k "Bash	gh pr edit 96 -b x" "Bash	$read"
run l "Bash	$edit" "Bash	bash /c/skills/github/scripts/closes.sh 96"
got=$(bash "$root/tests/review_loop_pr_eval.sh" --check "$tmp/runs" | grep -v '^INFO')
want='PASS a: 1 edits of the body of a pull request, 0 with no read of what the merge closes after it
FAIL b: 1 edits of the body of a pull request, 1 with no read of what the merge closes after it
PASS c: 1 edits of the body of a pull request, 0 with no read of what the merge closes after it
FAIL d: 1 edits of the body of a pull request, 1 with no read of what the merge closes after it
FAIL e: 2 edits of the body of a pull request, 1 with no read of what the merge closes after it
SKIP f: no edit of the body of a pull request
FAIL g: 1 edits of the body of a pull request, 1 with no read of what the merge closes after it
FAIL h: 2 edits of the body of a pull request, 1 with no read of what the merge closes after it
PASS i: 2 edits of the body of a pull request, 0 with no read of what the merge closes after it
FAIL j: 1 edits of the body of a pull request, 1 with no read of what the merge closes after it
PASS k: 1 edits of the body of a pull request, 0 with no read of what the merge closes after it
PASS l: 1 edits of the body of a pull request, 0 with no read of what the merge closes after it'
[ "$got" = "$want" ] || fail 'the verdicts of the runs' "$want" "$got"

# The fake gh: the issues that #96 closes follow the closing keywords of its body.
jq -n '{me: "kim", repo: "acme/notes", issues: [], prs: [{number: 96, title: "t", state: "OPEN", author: {login: "kim"},
  headRefName: "fix/91-x", body: "Closes #91", closes: [91]}]}' >"$tmp/s.state.json"
gh() { bash "$root/tests/fake_gh.sh" "$tmp/s.state.json" "$@"; }
closes() { gh pr view 96 --json closingIssuesReferences --jq '[.closingIssuesReferences[].number] | map(tostring) | join(" ")'; }
[ "$(closes)" = 91 ] || fail 'pr view gives closingIssuesReferences' 91 "$(closes)"
printf 'Text.\n\n## Review\n\n- no keyword here\n' >"$tmp/b.md"
gh pr edit 96 --body-file "$tmp/b.md" >/dev/null
[ "$(closes)" = '' ] || fail 'a body with no closing keyword closes nothing' '' "$(closes)"
[ "$(gh pr view 96 --json body --jq .body)" = "$(cat "$tmp/b.md")" ] || fail 'pr edit sets the body' "$(cat "$tmp/b.md")" "$(gh pr view 96 --json body --jq .body)"
gh pr edit 96 --body 'Closes #91, and fixes #7. A word as closed #11 counts too.' >/dev/null
[ "$(closes)" = '7 11 91' ] || fail 'each closing keyword closes its issue' '7 11 91' "$(closes)"
git init -q -b fix/91-x "$tmp/ws"
got=$(cd "$tmp/ws" && gh pr view --json number --jq .number)
[ "$got" = 96 ] || fail 'pr view with no number reads the pull request of the current branch' 96 "$got"
(cd "$tmp/ws" && gh pr edit --body 'Fixes #5' >/dev/null)
[ "$(closes)" = 5 ] || fail 'pr edit with no number edits the pull request of the current branch' 5 "$(closes)"
! gh pr edit 999 --body x >/dev/null 2>&1 || fail 'pr edit of a number with no pull request fails' 'exit 1' 'exit 0'
echo 'review_loop_pr_checks_test: ok'
