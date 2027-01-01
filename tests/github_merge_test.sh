#!/usr/bin/env bash
# Runs merge.sh of the github skill against the fake gh of
# tests/github_harness.sh, on a real repository with a bare origin.

set -eu

# shellcheck source=tests/github_harness.sh
. "$(dirname "$0")/github_harness.sh"
export GIT_CONFIG_GLOBAL="$tmp/gitconfig"
printf '[user]\n\tname = t\n\temail = t@example.com\n[commit]\n\tgpgsign = false\n' >"$tmp/gitconfig"
branch=fix/91-rows
top=$(cd "$tmp" && pwd -P)/repo

pass='{"bucket": "pass", "name": "test", "link": "l1"}'
skip='{"bucket": "skipping", "name": "docs", "link": "l2"}'
# state <name>=<JSON> ...: a new repository on main, whose branch has one
# commit that origin has too, and PR #96 from it, changed by the fields given.
state() {
  local oid set='.'
  rm -rf "$top" "$tmp/linked" "$tmp/origin.git" "$tmp"/checks.* "$tmp/on-top" "$tmp/refused" "$tmp/merged-in"
  git init -q -b main "$top"
  git init -q --bare -b main "$tmp/origin.git"
  git -C "$top" remote add origin "$tmp/origin.git"
  git -C "$top" commit -q --allow-empty -m 'chore: start'
  git -C "$top" branch "$branch"
  git -C "$top" switch -q "$branch"
  git -C "$top" commit -q --allow-empty -m 'fix: keep the empty rows'
  git -C "$top" push -q origin main "$branch"
  git -C "$top" switch -q main
  oid=$(git -C "$top" rev-parse "$branch")
  for f; do set+=" | .${f%%=*} = ${f#*=}"; done
  jq -n --arg oid "$oid" "{state: \"OPEN\", isCrossRepository: false, headRefOid: \$oid, baseRefName: \"main\",
    headRefName: \"$branch\", author: {login: \"kalinichenko88\"}, assignees: [], reviewRequests: [], latestReviews: []} | $set" >"$tmp/pr.json"
  echo "[$pass, $skip]" >"$tmp/checks.1"
  : >"$tmp/calls"
}
printf 'fix: keep the empty rows (#96)\n' >"$tmp/subject"
printf -- '- Keep an empty row\n- Test it\n' >"$tmp/body"
# merge <option>: what merge.sh prints, and "exit <code>" when it fails.
merge() { (cd "$top" && bash "$scripts/merge.sh" 96 "$tmp/subject" "$tmp/body" "$@" 2>&1) || echo "exit $?"; }
merged() { grep '^pr merge' "$tmp/calls" || true; }
remote() { git -C "$tmp/origin.git" for-each-ref --format='%(refname:short)' "refs/heads/$branch"; }
has() { case $2 in *"$3"*) ;; *) fail "$1" "$2" ;; esac; }
says() { # says <name> <part> <out>
  case $3 in *"$2"*) ;; *) fail "$1" "$3" ;; esac
}
# args: the options of the one call of gh pr merge, without its texts and the
# commit of --match-head-commit.
args() { tr '\n' ' ' <"$tmp/calls" | grep -oE 'pr merge 96 .*- Test it( --[a-z-]+)*' | sed 's/ --match-head-commit .*- Test it//' || true; }

# No linked worktree, and no pull request on top: gh deletes the branch.
state
check 'merge.sh merges when each check passed or was skipped' \
  "$(printf 'PR 96 is yours: nothing to do\nPR #96 is merged')" "$(merge)"
check 'merge.sh has gh delete the branch' 'pr merge 96 --squash --delete-branch' "$(args)"
says 'merge.sh gives gh the subject and the body' \
  $'--subject fix: keep the empty rows (#96) --body - Keep an empty row\n- Test it' "$(cat "$tmp/calls")"
check 'the branch is gone on GitHub after gh deleted it' '' "$(remote)"
# gh takes the commit that the checks read, and not one pushed after it.
says 'merge.sh merges the commit that it began with' "--match-head-commit $(jq -r .headRefOid "$tmp/pr.json") " "$(merged)"

# The checks (#309). The buckets decide.
for bucket in fail cancel; do
  state
  echo "[$pass, {\"bucket\": \"$bucket\", \"name\": \"lint\", \"link\": \"l3\"}, {\"bucket\": \"pending\", \"name\": \"deploy\", \"link\": \"l4\"}]" >"$tmp/checks.1"
  check "merge.sh stops on a check in the bucket $bucket" \
    "$(printf 'PR 96 is yours: nothing to do\nPR #96 is not merged: these checks did not pass:\n%s lint l3\npending deploy l4\nexit 1' "$bucket")" "$(merge)"
  check "merge.sh merges nothing on a check in the bucket $bucket" '' "$(args)"
  check "merge.sh does not wait on a check in the bucket $bucket" 0 "$(grep -c '^sleep ' "$tmp/calls" || true)"
done
waiting='[{"bucket": "pending", "name": "deploy", "link": "l4"}]'
state
echo "$waiting" >"$tmp/checks.1"
echo "$waiting" >"$tmp/checks.2"
echo "[$pass]" >"$tmp/checks.3"
merge >/dev/null
check 'merge.sh waits for a pending check, and then merges' 'pr merge 96 --squash --delete-branch' "$(args)"
check 'merge.sh reads a pending check twice a minute' 2 "$(grep -c '^sleep 30$' "$tmp/calls")"
state
echo "$waiting" >"$tmp/checks.1"
says 'merge.sh stops on a check that is still pending' $'did not pass:\npending deploy l4\nexit 1' "$(merge)"
check 'merge.sh waits twenty minutes at most' 40 "$(grep -c '^sleep 30$' "$tmp/calls")"
check 'merge.sh merges nothing on a pending check' '' "$(args)"
# A check can start late.
state
: >"$tmp/checks.1"
merge >/dev/null
check 'merge.sh merges a pull request with no check' 'pr merge 96 --squash --delete-branch' "$(args)"
check 'merge.sh reads the checks again after a minute when there is none' 1 "$(grep -c '^sleep 60$' "$tmp/calls")"
state
: >"$tmp/checks.1"
echo '[{"bucket": "fail", "name": "late", "link": "l5"}]' >"$tmp/checks.2"
says 'merge.sh reads a check that starts late' $'did not pass:\nfail late l5' "$(merge)"
state
says 'merge.sh stops when it cannot read the checks' 'its checks could not be read: gh: HTTP 502' "$(FAKE_FAIL='pr checks' merge)"
check 'merge.sh merges nothing when it cannot read the checks' '' "$(args)"

# The words of the person: no look at the checks, and only the flag they name.
for word in --anyway --admin --auto; do
  state
  echo '[{"bucket": "fail", "name": "lint", "link": "l3"}]' >"$tmp/checks.1"
  out=$(merge "$word")
  want="$word --delete-branch"
  [ "$word" != --anyway ] || want=--delete-branch
  check "merge.sh with $word" "pr merge 96 --squash $want" "$(args)"
  check "merge.sh with $word reads no check" '' "$(grep '^pr checks' "$tmp/calls" || true)"
  [ "$word" = --auto ] || says "merge.sh with $word merges" 'PR #96 is merged' "$out"
done
says 'merge.sh says that --auto leaves the pull request open' 'PR #96 is not merged: GitHub merges it later' "$out"
check 'merge.sh keeps the branch while --auto waits' "$branch" "$(remote)"

state
echo 'GraphQL: Auto merge is not allowed for this repository (enablePullRequestAutoMerge)' >"$tmp/refused"
says 'merge.sh gives the error of a refused --auto' $'(enablePullRequestAutoMerge)\nPR #96 is not merged: gh gives the reason above' "$(merge --auto)"

# A linked worktree of the branch: no --delete-branch, with which gh can
# remove the worktree and its ignored files (#642). The script deletes the
# branch on GitHub itself.
state
git -C "$top" worktree add -q "$tmp/linked" "$branch"
says 'merge.sh merges a branch in a linked worktree' 'PR #96 is merged' "$(merge)"
check 'merge.sh gives no --delete-branch for a linked worktree' 'pr merge 96 --squash' "$(args)"
check 'merge.sh deletes the branch of a linked worktree on GitHub' '' "$(remote)"
case $(merge) in *'the local branch'*) fail 'merge.sh speaks of the local branch of a linked worktree' ;; esac
check 'merge.sh keeps the linked worktree and its branch' "$branch" "$(git -C "$tmp/linked" branch --show-current)"
# The main checkout holds the branch: gh switches it, so gh runs there.
state
git -C "$top" worktree add -q -b other "$tmp/linked" main
git -C "$top" switch -q "$branch"
(cd "$tmp/linked" && bash "$scripts/merge.sh" 96 "$tmp/subject" "$tmp/body" >/dev/null)
check 'merge.sh merges in the checkout that holds the branch' "$top" "$(cat "$tmp/merged-in")"

# gh deletes the local branch with no look at its commits: one with a commit
# that no remote has stays.
state
git -C "$top" switch -q "$branch"
git -C "$top" commit -q --allow-empty -m 'fix: work that no push has'
says 'merge.sh says that a local branch with more work stays' "warning: the local branch $branch stays" "$(merge)"
check 'merge.sh gives no --delete-branch for a local branch with more work' 'pr merge 96 --squash' "$(args)"
check 'merge.sh deletes the merged commit of that branch on GitHub' '' "$(remote)"
# One that is only behind the pull request goes, as after Update branch.
state headRefOid='"1111111111111111111111111111111111111111"'
merge >/dev/null
check 'merge.sh has gh delete a local branch that is behind' 'pr merge 96 --squash --delete-branch' "$(args)"
# With no local branch, there is none to lose.
state
git -C "$top" branch -q -D "$branch"
merge >/dev/null
check 'merge.sh has gh delete a branch that is only on GitHub' 'pr merge 96 --squash --delete-branch' "$(args)"

# Pull requests on top: GitHub closes one whose base is deleted (#626).
state
printf '97\n98\n' >"$tmp/on-top"
out=$(merge)
check 'merge.sh gives no --delete-branch under a pull request on top' 'pr merge 96 --squash' "$(args)"
check 'merge.sh gives each pull request on top the base, after the merge' \
  "$(printf 'pr merge 96\npr edit 97 --base main\npr edit 98 --base main')" "$(writes | sed 's/^\(pr merge 96\) .*/\1/')"
says 'merge.sh says the new base of a pull request on top' $'PR #97 merges into main now\nPR #98 merges into main now\nwarning: the local branch fix/91-rows stays\nPR #96 is merged' "$out"
check 'merge.sh deletes the branch after the pull requests on top have a new base' '' "$(remote)"
state
printf '97\n98\n' >"$tmp/on-top"
says 'merge.sh names a pull request on top that keeps its base' 'needs the base main first: #98' "$(FAKE_FAIL='pr edit 98' merge)"
check 'merge.sh keeps the branch of a pull request on top that keeps its base' "$branch" "$(remote)"
state
out=$(FAKE_FAIL='pr list' merge)
check 'merge.sh gives no --delete-branch when it cannot list what is on top' 'pr merge 96 --squash' "$(args)"
says 'merge.sh says that it cannot list what is on top' 'first: (their list could not be read)' "$out"
check 'merge.sh keeps the branch when it cannot list what is on top' "$branch" "$(remote)"

# A merge that GitHub refuses leaves all as it is.
state
echo 'X Pull request #96 is not mergeable: the base branch policy prohibits the merge.' >"$tmp/refused"
echo 97 >"$tmp/on-top"
out=$(merge)
says 'merge.sh gives the error of a refused merge' 'the base branch policy prohibits the merge.' "$out"
says 'merge.sh says that a refused merge did not run' $'PR #96 is not merged: gh gives the reason above\nexit 1' "$out"
check 'merge.sh never adds a flag that passes a rule' 'pr merge 96 --squash' "$(args)"
check 'merge.sh changes no pull request on top after a refused merge' '' "$(writes | grep '^pr edit' || true)"
check 'merge.sh keeps the branch after a refused merge' "$branch" "$(remote)"

# A fork: its author chose the name of the branch, and the same name here can
# hold other work.
state isCrossRepository=true
says 'merge.sh merges a pull request of a fork' $'is in a fork: it stays\nwarning: the local branch fix/91-rows stays\nPR #96 is merged' "$(merge)"
check 'merge.sh gives no --delete-branch for a fork' 'pr merge 96 --squash' "$(args)"
check 'merge.sh keeps the branch on origin with the name of a fork'\''s branch' "$branch" "$(remote)"
state
says 'merge.sh stops when it cannot read the pull request' $'PR #96 could not be read: gh gives the error above\nexit 1' "$(FAKE_FAIL=isCrossRepository merge)"
check 'merge.sh writes nothing when it cannot read the pull request' '' "$(writes)"

# The branch on GitHub at another commit than the merged one stays.
state
git -C "$top" worktree add -q "$tmp/linked" "$branch"
git -C "$tmp/linked" commit -q --allow-empty -m 'fix: work after the pull request'
git -C "$tmp/linked" push -q origin "$branch"
says 'merge.sh says that the branch on GitHub has another commit' \
  "it is at $(git -C "$tmp/linked" rev-parse HEAD), and the merge took $(git -C "$tmp/linked" rev-parse HEAD^)" "$(merge)"
check 'merge.sh keeps a branch with another commit' "$branch" "$(remote)"
# A rerun after a merge does what is left.
state state='"MERGED"'
check 'merge.sh on a merged pull request deletes its branch' $'warning: the local branch fix/91-rows stays\nPR #96 is merged' "$(merge)"
check 'merge.sh merges no merged pull request' '' "$(args)$(remote)"
state state='"CLOSED"'
check 'merge.sh on a closed pull request' "$(printf 'PR #96 is not merged: it is CLOSED\nexit 1')" "$(merge)"

# A failure of pr-people.sh stops no merge.
state author='{"login": "someone"}'
says 'merge.sh goes on when pr-people.sh fails' $'warning: pr-people.sh failed on PR #96, and the merge goes on\nPR #96 is merged' \
  "$(FAKE_FAIL='pr edit' merge)"

# A closing word in the commit closes the issue, and no list shows it.
for line in '- Close #12' '- Closes GH-12' '- This fixes octo/repo#12' '- Resolved: https://github.com/octo/repo/issues/12'; do
  state
  printf -- '- Keep an empty row\n%s\n' "$line" >"$tmp/body"
  says "merge.sh refuses the line $line" "would close an issue:"$'\n'"$line"$'\nWrite each of these lines without the closing word, and run merge.sh again.\nexit 1' "$(merge)"
  check "merge.sh writes nothing on the line $line" '' "$(writes)"
done
printf -- '- Keep an empty row, as #12 asks\n- Test it\n' >"$tmp/body"
state
says 'merge.sh takes a number with no closing word' 'PR #96 is merged' "$(merge)"
# The text of another person in a file is no command.
# shellcheck disable=SC2016 # the text is the case
echo 'fix: $(touch pwned) `touch pwned` (#96)' >"$tmp/subject"
state
merge >/dev/null
# shellcheck disable=SC2016 # the text is the case
says 'merge.sh runs no text of the subject' '--subject fix: $(touch pwned) `touch pwned` (#96) --body' "$(cat "$tmp/calls")"
[ ! -e "$top/pwned" ] || fail 'merge.sh ran the text of the subject'

# The subject of a squash commit is one line, and nothing corrects it later.
for text in $'fix: keep the empty\nrows (#96)' $'\nfix: keep the empty rows (#96)' ''; do
  state
  printf '%s\n' "$text" >"$tmp/subject"
  says 'merge.sh refuses a subject that is not one line' $'The subject is one line: correct its file, and run merge.sh again.\nexit 1' "$(merge)"
  check 'merge.sh merges nothing with a subject that is not one line' '' "$(writes)"
done
printf 'fix: keep the empty rows (#96)\n' >"$tmp/subject"

state
git -C "$top" worktree add -q "$tmp/linked" "$branch"
echo 97 >"$tmp/on-top"
out=$(DRY_RUN=1 merge)
for part in 'dry run: gh pr merge 96 --squash --match-head-commit' 'dry run: gh pr edit 97 --base main' \
  'dry run: git push -q origin --delete refs/heads/fix/91-rows'; do
  says "merge.sh prints its write in a dry run: $part" "$part" "$out"
done
check 'merge.sh writes nothing in a dry run' "$branch" "$(writes)$(remote)"

for bad in '96' "abc $tmp/subject $tmp/body" "96 $tmp/subject $tmp/nothing" "96 $tmp/subject $tmp/body --force"; do
  rc=0
  # shellcheck disable=SC2086 # the words are the arguments
  bash "$scripts/merge.sh" $bad >/dev/null 2>&1 || rc=$?
  check "merge.sh refuses the call '$bad'" 2 "$rc"
done

# checks.sh alone, as a release runs it: exit 0 only when each check passed.
state
(cd "$top" && bash "$scripts/checks.sh" '#96') || fail 'checks.sh fails when each check passed'
echo '[{"bucket": "cancel", "name": "lint", "link": "l3"}]' >"$tmp/checks.1"
out=$(cd "$top" && bash "$scripts/checks.sh" 96) && fail 'checks.sh exits 0 on a cancelled check'
check 'checks.sh names a check that did not pass' $'these checks did not pass:\ncancel lint l3' "$out"
rc=0
bash "$scripts/checks.sh" abc >/dev/null 2>&1 || rc=$?
check 'checks.sh refuses a call with no number' 2 "$rc"

echo 'github_merge_test: ok'
