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
  local set='.'
  rm -rf "$top" "$tmp/linked" "$tmp/origin.git" "$tmp"/checks.* "$tmp/on-top" "$tmp/refused" "$tmp/default" "$tmp/rules" "$tmp/moved" "$tmp/lost"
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
    headRefName: \"$branch\", author: {login: \"kalinichenko88\"}, assignees: [], reviewRequests: [], latestReviews: [], mergeStateStatus: \"CLEAN\"} | $set" >"$tmp/pr.json"
  echo "[$pass, $skip]" >"$tmp/checks.1"
  : >"$tmp/calls"
}
printf 'fix: keep the empty rows (#96)\n' >"$tmp/subject"
printf -- '- Keep an empty row\n- Test it\n' >"$tmp/body"
# merge <option>: what merge.sh prints, and "exit <code>" when it fails.
merge() { (cd "$top" && bash "$scripts/merge.sh" 96 "$oid" "$tmp/subject" "$tmp/body" "$@" 2>&1) || echo "exit $?"; }
remote() { git -C "$tmp/origin.git" for-each-ref --format='%(refname:short)' "refs/heads/$branch"; }
here() { git -C "$top" for-each-ref --format='%(refname:short)' "refs/heads/$branch"; }
says() { # says <name> <part> <out>
  case $3 in *"$2"*) ;; *) fail "$1" "$3" ;; esac
}
# args: the options of the one call of gh pr merge, without its texts.
args() { tr '\n' ' ' <"$tmp/calls" | grep -oE 'pr merge 96 .*- Test it( --[a-z-]+)*' | sed "s/ --match-head-commit $oid --subject .*- Test it//" || true; }

state
check 'merge.sh merges when each check passed or was skipped' \
  "$(printf 'PR 96 is yours: nothing to do\nPR #96 is merged')" "$(merge)"
check 'merge.sh has gh delete nothing' 'pr merge 96 --squash' "$(args)"
says 'merge.sh gives gh the subject and the body' \
  $'--subject fix: keep the empty rows (#96) --body - Keep an empty row\n- Test it' "$(cat "$tmp/calls")"
check 'merge.sh deletes the branch on GitHub and here' '' "$(remote)$(here)"

# Only the commit that the person said yes to: a later one has no review.
state
git -C "$top" switch -q "$branch"
git -C "$top" commit -q --allow-empty -m 'fix: work after the review'
git -C "$top" push -q origin "$branch"
later=$(git -C "$top" rev-parse "$branch")
jq --arg oid "$later" '.headRefOid = $oid' "$tmp/pr.json" >"$tmp/pr.new" && mv "$tmp/pr.new" "$tmp/pr.json"
for word in '' --anyway; do
  says 'merge.sh stops on a commit after the one that it was given' "PR #96 is not merged: its last commit on GitHub is $later, and the person said yes to $oid." "$(merge ${word:+"$word"})"
done
check 'merge.sh writes nothing on a commit after the one that it was given' '' "$(writes)"
state
oid=${oid:0:12}
says 'merge.sh takes a short commit' 'PR #96 is merged' "$(merge)"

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
check 'merge.sh waits for a pending check, and then merges' 'pr merge 96 --squash' "$(args)"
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
check 'merge.sh merges a pull request with no check' 'pr merge 96 --squash' "$(args)"
check 'merge.sh reads the checks again after a minute when there is none' 1 "$(grep -c '^sleep 60$' "$tmp/calls")"
state
: >"$tmp/checks.1"
echo '[{"bucket": "fail", "name": "late", "link": "l5"}]' >"$tmp/checks.2"
says 'merge.sh reads a check that starts late' $'did not pass:\nfail late l5' "$(merge)"
state
says 'merge.sh stops when it cannot read the checks' 'its checks could not be read: gh: HTTP 502' "$(FAKE_FAIL='pr checks' merge)"
check 'merge.sh merges nothing when it cannot read the checks' '' "$(args)"

# An error of the read is no answer on a check that starts late.
state
echo error >"$tmp/checks.1"
: >"$tmp/checks.2"
echo '[{"bucket": "fail", "name": "late", "link": "l5"}]' >"$tmp/checks.3"
says 'merge.sh waits for a late check after an error' $'did not pass:\nfail late l5' "$(merge)"

# Only two errors, or two empty lists, one after the other are an answer.
for read in error ''; do
  state
  for n in 1 3; do echo ${read:+"$read"} | grep . >"$tmp/checks.$n" || true; done
  echo "$waiting" >"$tmp/checks.2"
  echo '[{"bucket": "fail", "name": "late", "link": "l5"}]' >"$tmp/checks.4"
  says "merge.sh counts the ${read:-empty} reads again after a good one" $'did not pass:\nfail late l5' "$(merge)"
done

# The words of the person: only the flag they name.
for word in --anyway --admin; do
  state
  echo '[{"bucket": "fail", "name": "lint", "link": "l3"}]' >"$tmp/checks.1"
  out=$(merge "$word")
  want=" $word"
  [ "$word" != --anyway ] || want=''
  check "merge.sh with $word" "pr merge 96 --squash$want" "$(args)"
  check "merge.sh with $word reads no check" '' "$(grep '^pr checks' "$tmp/calls" || true)"
  says "merge.sh with $word merges" 'PR #96 is merged' "$out"
done
# gh merges at once with --auto when no rule holds the pull request back, and
# GitHub can still be computing that state.
for ready in CLEAN HAS_HOOKS UNSTABLE UNKNOWN; do
  state "mergeStateStatus=\"$ready\""
  echo '[{"bucket": "fail", "name": "lint", "link": "l3"}]' >"$tmp/checks.1"
  says "merge.sh looks at the checks with --auto in the state $ready" $'did not pass:\nfail lint l3' "$(merge --auto)"
  check "merge.sh merges nothing with --auto on a failed check in the state $ready" '' "$(args)"
done
state
says 'merge.sh merges with --auto when the checks passed and no rule is left' 'PR #96 is merged' "$(merge --auto)"
# Else GitHub waits, for days too, and the script does not.
state 'mergeStateStatus="BLOCKED"'
echo "$waiting" >"$tmp/checks.1"
out=$(merge --auto)
check 'merge.sh gives --auto to gh' 'pr merge 96 --squash --auto' "$(args)"
check 'merge.sh does not wait with --auto while a rule holds' '' "$(grep '^pr checks' "$tmp/calls" || true)"
says 'merge.sh says that --auto leaves the pull request open' \
  "PR #96 is not merged: GitHub merges it when the rules of the repository hold. Say here when it did: this command then does the rest, with the same commit, $oid" "$out"
check 'merge.sh keeps the branch while --auto waits' "$branch" "$(remote)"

state
echo 'GraphQL: Auto merge is not allowed for this repository (enablePullRequestAutoMerge)' >"$tmp/refused"
says 'merge.sh gives the error of a refused --auto' $'(enablePullRequestAutoMerge)\nPR #96 is not merged: gh gives the reason above' "$(merge --auto)"

# The branch here goes only at the merged commit, and not out of a linked
# worktree, which holds ignored files (#642): Cleanup decides on both.
state
git -C "$top" worktree add -q "$tmp/linked" "$branch"
check 'merge.sh says nothing of the branch of a linked worktree' $'PR 96 is yours: nothing to do\nPR #96 is merged' "$(merge)"
check 'merge.sh deletes the branch of a linked worktree on GitHub' '' "$(remote)"
check 'merge.sh keeps the linked worktree and its branch' "$branch" "$(git -C "$tmp/linked" branch --show-current)"
# The main checkout holds the branch: it goes to the base, with the merge.
state
git -C "$top" switch -q "$branch"
git -C "$top" worktree add -q -b other "$tmp/linked" main
git -C "$tmp/linked" commit -q --allow-empty -m 'fix: the squash commit'
git -C "$tmp/linked" push -q origin other:main
(cd "$tmp/linked" && bash "$scripts/merge.sh" 96 "$oid" "$tmp/subject" "$tmp/body" >/dev/null)
check 'merge.sh deletes the branch of the main checkout' '' "$(here)"
check 'merge.sh leaves the main checkout on the merge' 'main fix: the squash commit' \
  "$(git -C "$top" branch --show-current) $(git -C "$top" log -1 --format=%s)"
state
git -C "$top" switch -q "$branch"
git -C "$top" remote set-url origin "$tmp/nothing.git"
says 'merge.sh says that the main checkout is without the merge' \
  "warning: $top is on main, without the merge: git could not pull"$'\nPR #96 is merged' "$(merge)"
# Changes that git cannot carry to the base.
state
echo base >"$top/rows"
git -C "$top" add rows
git -C "$top" commit -q -m 'fix: rows on main'
git -C "$top" switch -q "$branch"
echo mine >"$top/rows"
out=$(merge)
says 'merge.sh says that git keeps the branch' $'git gives the error above\nPR #96 is merged' "$out"
check 'merge.sh keeps the changes of the main checkout' "$branch mine" "$(git -C "$top" branch --show-current) $(cat "$top/rows")"
# A commit that is only here, also when this clone saw it on GitHub once (the
# branch there can go back by force).
for seen in '' yes; do
  state
  git -C "$top" switch -q "$branch"
  git -C "$top" commit -q --allow-empty -m 'fix: work that the pull request does not have'
  mine=$(git -C "$top" rev-parse "$branch")
  [ -z "$seen" ] || git -C "$top" update-ref "refs/remotes/origin/$branch" "$mine"
  says 'merge.sh says that a local branch with more work stays' \
    "warning: the local branch $branch stays: it is at $mine, and the merge took $oid"$'\nPR #96 is merged' "$(merge)"
  check 'merge.sh keeps a local branch with more work' "$branch" "$(here)"
  check 'merge.sh deletes the merged commit of that branch on GitHub' '' "$(remote)"
done

# Pull requests on top: GitHub closes one whose base is deleted (#626).
state
printf '97\n98\n' >"$tmp/on-top"
out=$(merge)
check 'merge.sh gives each pull request on top the base, after the merge' \
  "$(printf 'pr merge 96\npr edit 97 --base main\npr edit 98 --base main')" "$(writes | sed 's/^\(pr merge 96\) .*/\1/')"
says 'merge.sh says the new base of a pull request on top' $'PR #97 merges into main now\nPR #98 merges into main now\nPR #96 is merged' "$out"
check 'merge.sh deletes the branch after the pull requests on top have a new base' '' "$(remote)"
state
printf '97\n98\n' >"$tmp/on-top"
says 'merge.sh names a pull request on top that keeps its base' 'needs the base main first: #98' "$(FAKE_FAIL='pr edit 98' merge)"
check 'merge.sh keeps the branch of a pull request on top that keeps its base' "$branch" "$(remote)"
state
says 'merge.sh says that it cannot list what is on top' 'first: (their list could not be read)' "$(FAKE_FAIL='pr list' merge)"
check 'merge.sh keeps the branch when it cannot list what is on top' "$branch" "$(remote)"

# The answer on the result of the merge can be lost.
state
: >"$tmp/lost"
says 'merge.sh says to run it again when the result of the merge is not known' \
  $'The merge of PR #96 ran, with no answer on its result: run merge.sh again.\nexit 1' "$(merge)"
check 'merge.sh keeps the branch when the result of the merge is not known' "$branch" "$(remote)"

# A branch that other work uses, as main in a merge into a release: it stays,
# and the pull requests into it keep their base.
for case in default protection ruleset; do
  state
  echo 97 >"$tmp/on-top"
  case $case in
    default) echo "$branch" >"$tmp/default" ;;
    protection) echo '[{"refUpdateRule": {"allowsDeletions": false}}]' >"$tmp/rules" ;;
    ruleset) echo '[{"rules": {"nodes": [{"type": "UPDATE"}, {"type": "DELETION"}]}}]' >"$tmp/rules" ;;
  esac
  says "merge.sh says that a branch stays: $case" "warning: the branch $branch stays, here and on GitHub" "$(merge)"
  check "merge.sh keeps a branch here and on GitHub: $case" "$branch$branch" "$(remote)$(here)"
  check "merge.sh changes no pull request into a branch that stays: $case" '' "$(writes | grep '^pr edit' || true)"
done

# Each branch of a repository can have rules that forbid no deletion.
state
echo '[{"refUpdateRule": {"allowsDeletions": true}, "rules": {"nodes": [{"type": "REQUIRED_SIGNATURES"}]}}]' >"$tmp/rules"
merge >/dev/null
check 'merge.sh deletes a branch whose rules forbid no deletion' '' "$(remote)$(here)"
state
says 'merge.sh says that it cannot read the branch on GitHub' \
  "warning: the branch $branch could not be read on GitHub: it can still be there, and here" "$(FAKE_FAIL='ref(qualifiedName' merge)"
check 'merge.sh keeps a branch that it cannot read on GitHub' "$branch$branch" "$(remote)$(here)"
# origin can be another repository than that of the pull request, as a fork of
# it: GitHub, not origin, holds the branch.
state
git -C "$top" remote set-url origin "$tmp/nothing.git"
check 'merge.sh deletes the branch with no use of origin' $'PR 96 is yours: nothing to do\nPR #96 is merged' "$(merge)"
check 'merge.sh deletes the branch in the repository of the pull request' '' "$(remote)$(here)"

# A merge that GitHub refuses leaves all as it is.
state
echo 'X Pull request #96 is not mergeable: the base branch policy prohibits the merge.' >"$tmp/refused"
echo 97 >"$tmp/on-top"
out=$(merge)
says 'merge.sh gives the error of a refused merge' 'the base branch policy prohibits the merge.' "$out"
says 'merge.sh says that a refused merge did not run' $'PR #96 is not merged: gh gives the reason above\nexit 1' "$out"
check 'merge.sh never adds a flag that passes a rule' 'pr merge 96 --squash' "$(args)"
check 'merge.sh changes no pull request on top after a refused merge' '' "$(writes | grep '^pr edit' || true)"
check 'merge.sh keeps the branch after a refused merge' "$branch$branch" "$(remote)$(here)"

# A fork: its author chose the name of the branch, as main, and the same name
# here is other work.
state isCrossRepository=true
check 'merge.sh merges a pull request of a fork' \
  $'PR 96 is yours: nothing to do\nThe branch fix/91-rows is in a fork: it stays, and so does a local branch of the name\nPR #96 is merged' "$(merge)"
check 'merge.sh keeps the branches with the name of a fork'\''s branch' "$branch$branch" "$(remote)$(here)"
state
says 'merge.sh stops when it cannot read the pull request' $'PR #96 could not be read: gh gives the error above\nexit 1' "$(FAKE_FAIL=isCrossRepository merge)"
check 'merge.sh writes nothing when it cannot read the pull request' '' "$(writes)"

# The branch on GitHub at another commit than the merged one is new work, and
# so are the pull requests into it.
state state='"MERGED"'
git -C "$top" worktree add -q "$tmp/linked" "$branch"
git -C "$tmp/linked" commit -q --allow-empty -m 'fix: work after the merge'
git -C "$tmp/linked" push -q origin "$branch"
echo 97 >"$tmp/on-top"
says 'merge.sh says that the branch on GitHub has another commit' "it is at $(git -C "$tmp/linked" rev-parse HEAD), and the merge took $oid" "$(merge)"
check 'merge.sh keeps a branch with another commit' "$branch" "$(remote)"
check 'merge.sh changes no pull request into a branch with another commit' '' "$(writes)"
# A push between the look and the deletion.
state
: >"$tmp/moved"
says 'merge.sh says that a branch which moved stays' "warning: GitHub did not delete the branch $branch" "$(merge)"
check 'merge.sh deletes no commit that came after its look' "$branch" "$(remote)"
# A rerun after a merge does what is left.
state state='"MERGED"'
check 'merge.sh on a merged pull request deletes its branch' 'PR #96 is merged' "$(merge)"
check 'merge.sh merges no merged pull request' '' "$(args)$(remote)$(here)"
# After --auto, GitHub can merge a commit that came later.
state state='"MERGED"'
merged=$oid oid=$(git -C "$top" rev-parse main)
says 'merge.sh says that GitHub merged another commit' \
  "warning: GitHub merged $merged, and the person said yes to $oid"$'\nPR #96 is merged' "$(merge)"
# GitHub can delete the branch itself.
state state='"MERGED"'
git -C "$tmp/origin.git" update-ref -d "refs/heads/$branch"
check 'merge.sh takes a branch that GitHub deleted' 'PR #96 is merged' "$(merge)"
check 'merge.sh deletes the local branch of one that GitHub deleted' '' "$(here)"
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
echo 'fix: closes #12 (#96)' >"$tmp/subject"
state
says 'merge.sh refuses a closing word in the subject' $'would close an issue:\nfix: closes #12 (#96)' "$(merge)"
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
git -C "$top" switch -q "$branch"
echo 97 >"$tmp/on-top"
out=$(DRY_RUN=1 merge)
for part in 'dry run: gh pr merge 96 --squash --match-head-commit' 'dry run: gh pr edit 97 --base main' \
  'dry run: gh api graphql --silent -f repo=R_1 -f ref=refs/heads/fix/91-rows -f at=' "dry run: git -C $top switch -q main" 'dry run: git branch -q -D fix/91-rows'; do
  says "merge.sh prints its write in a dry run: $part" "$part" "$out"
done
check 'merge.sh writes nothing in a dry run' "$branch$branch" "$(writes)$(remote)$(here)"

for bad in '96' "abc $oid $tmp/subject $tmp/body" "96 $tmp/subject $tmp/body" "96 main $tmp/subject $tmp/body" \
  "96 $oid $tmp/subject $tmp/nothing" "96 $oid $tmp/subject $tmp/body --force"; do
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
