#!/usr/bin/env bash
# Runs add-finding.sh, take-in-check.sh, closes.sh and pr-people.sh of the
# github skill against the fake gh of tests/github_harness.sh.

set -eu

# shellcheck source=tests/github_harness.sh
. "$(dirname "$0")/github_harness.sh"

# add-finding.sh refuses a busy host and a full one, and writes nothing.
printf '## Also: the scout misses a cited line\n\nWhere: scout.md:26.\n' >"$tmp/section.md"
add() { bash "$scripts/add-finding.sh" 5 "$tmp/section.md" 'New title' "$@"; }
# Sets #5 with no open pull request, so that its status: is free, changed by
# the jq filter $1.
host() { answer ".timelineItems.nodes = [] | $1"; }

# Your own entries make a host busy too: another session of yours can work on
# it, as #119 was while a session worked on it.
for case in 'yours|. + {assignees: {nodes: [{login: "kalinichenko88"}]}, linkedBranches: {nodes: [{ref: {name: "fix/5-citations"}}]}}|it is busy: assigned to you, branch fix/5-citations' \
  'busy|.assignees.nodes = [{login: "someone"}]|it is busy: assigned to someone' \
  'in progress|.labels.nodes += [{name: "in progress"}]|it is busy: label in progress' \
  'full|.body += "\n## Also: one\n## Also: two\n"|it holds 2 added findings already' \
  'closed|.state = "CLOSED"|it is closed' \
  'pull request|{__typename: "PullRequest", number: 5, title: "t", state: "OPEN", body: ""}|it is a pull request'; do
  IFS='|' read -r name change reason <<<"$case"
  host "$change"
  : >"$tmp/calls"
  out=$(add) && fail "add-finding.sh wrote to a $name host"
  case $out in *"$reason"*) ;; *) fail "add-finding.sh on a $name host" "$out" ;; esac
  check "add-finding.sh writes nothing to a $name host" '' "$(writes)"
done
# As recorded, #5's one open pull request is #9, which you wrote.
answer .
: >"$tmp/calls"
out=$(add) && fail 'add-finding.sh wrote to a host with your open PR'
case $out in *'it is busy: PR #9 by you'*) ;; *) fail 'add-finding.sh on a host with your open PR' "$out" ;; esac
check 'add-finding.sh writes nothing to a host with your open PR' '' "$(writes)"

# A free host takes the finding. DRY_RUN=1 prints the writes and runs none.
host .
: >"$tmp/calls"
out=$(DRY_RUN=1 add bug)
case $out in *'dry run: gh issue edit 5 --title New\ title --body-file '*'--add-label bug'*'dry run: gh issue comment 5'*) ;;
  *) fail 'add-finding.sh with DRY_RUN=1 prints its writes' "$out" ;;
esac
[ -f "$(sed -n 's/.*--body-file \([^ ]*\) .*/\1/p' <<<"$out")" ] || fail 'a dry run keeps the body it names'
check 'add-finding.sh with DRY_RUN=1 runs no write' '' "$(writes)"

# Without it, the body keeps the old text and gains the section.
host .
: >"$tmp/calls"
add >/dev/null
check 'add-finding.sh edits and comments' \
  "$(printf 'issue edit 5 --title New title --body-file %s\nissue comment 5 --body Added to the body: the scout misses a cited line.' \
    "$(sed -n 's/^issue edit 5 --title New title --body-file //p' "$tmp/calls")")" "$(writes)"
check 'the new body is the old one and the section' \
  "$(jq -r .data.repository.n5.body "$fixtures/tracker.json"; echo; cat "$tmp/section.md")" "$(cat "$tmp/body")"
stops add-finding.sh 1 5 "$tmp/section.md" 'New title'

# The comment fails after the edit. The rerun reads the edited body, finds the
# section there, adds the label again without the body or the title, and
# comments, on a host with no added finding before and on one with one before.
for change in . '.body += "\n## Also: one\n"'; do
  host "$change"
  rm -f "$tmp/body"
  FAKE_FAIL='issue comment' add bug >/dev/null 2>&1 && fail 'add-finding.sh passed with a failed comment'
  [ -f "$tmp/body" ] || fail "add-finding.sh did not edit before the comment ($change)"
  host ".body = $(jq -Rs . "$tmp/body")"
  : >"$tmp/calls"
  out=$(add bug) || fail "a rerun of add-finding.sh after a failed comment ($change)" "$out"
  check "a rerun after a failed comment leaves the body ($change)" \
    "$(printf 'issue edit 5 --add-label bug\nissue comment 5 --body Added to the body: the scout misses a cited line.')" \
    "$(writes)"
  check "the body holds the section once ($change)" 1 \
    "$(grep -cxF '## Also: the scout misses a cited line' "$tmp/body")"
done

# A dry rerun with no label prints only the comment, and removes the body that
# no printed edit names.
rm -f "$tmp"/body.*
host '.body += "\n## Also: the scout misses a cited line\n"'
check 'a dry rerun with no label only comments' \
  'dry run: gh issue comment 5 --body Added\ to\ the\ body:\ the\ scout\ misses\ a\ cited\ line.' "$(DRY_RUN=1 add)"
check 'a dry rerun leaves no body' '' "$(find "$tmp" -maxdepth 1 -name 'body.*')"

# A refusal before the body read leaves the file that the caller's $body
# names. One after it, in a dry run, removes its own body.
touch "$tmp/keep"
for change in '.state = "CLOSED"' '.body += "\n## Also: one\n## Also: two\n"'; do
  host "$change"
  body=$tmp/keep DRY_RUN=1 add >/dev/null && fail "add-finding.sh passed on a refused host ($change)"
  [ -f "$tmp/keep" ] || fail "a refusal removed the file that \$body names ($change)"
  check "a refused dry run leaves no body ($change)" '' "$(find "$tmp" -maxdepth 1 -name 'body.*')"
done

# take-in-check.sh, in a checkout of its own: it reads the local branches.
git init -q "$tmp/repo"
take() { (cd "$tmp/repo" && bash "$scripts/take-in-check.sh" "$@" 2>&1) || echo "exit $?"; }
answer . .data.repository.issue take-in-20.json
check 'take-in-check.sh on a free issue' 'take #20' "$(take 20)"
# As recorded, #231 is assigned to you and has nothing else: an assignee says
# who may take an issue, not that its work runs (#285). #285 is assigned to
# you, with the label in progress and a linked branch.
answer . .data.repository.issue take-in-231.json
check 'take-in-check.sh on an issue whose one mark is your assignee' 'take #231' "$(take 231)"
answer . .data.repository.issue take-in-285.json
check 'take-in-check.sh on an issue in progress' \
  "$(printf '#285: assigned to you\n#285: label in progress\n#285: branch fix/285-busy-by-work-not-assignee, 0 commits ahead of main, last commit 2026-11-11T13:26:37Z\nask where #285\nexit 1')" \
  "$(take 285)"
answer '.labels.nodes = [{name: "In Progress"}]' .data.repository.issue take-in-20.json
check 'take-in-check.sh on an issue in progress with no assignee' "$(printf '#20: label in progress\nask whose #20\nexit 1')" "$(take 20)"
answer '.state = "CLOSED" | .assignees.nodes = [{login: "someone"}, {login: "kalinichenko88"}]
  | .closedByPullRequestsReferences.nodes = [{number: 9, state: "OPEN", author: {login: "someone"}},
      {number: 10, state: "OPEN", author: {login: "kalinichenko88"}}]' .data.repository.issue take-in-20.json
check 'take-in-check.sh on an issue someone else has' \
  "$(printf '#20: closed\n#20: assigned to someone\n#20: assigned to you\n#20: PR #9 by someone is open and closes it\n#20: PR #10 by you is open and closes it\nwait #20\nexit 1')" \
  "$(take '#20')"
# As recorded, #167 is assigned to you and has a linked branch. With no local
# copy of the branch, the work can run on another computer.
answer . .data.repository.issue take-in-167.json
yours167='#167: assigned to you
#167: branch fix/167-architecture-lens-exit2, 0 commits ahead of main, last commit 2026-10-28T13:08:52Z'
check 'take-in-check.sh on an issue that is yours, with its branch not on this computer' \
  "$(printf '%s\nask where #167\nexit 1' "$yours167")" "$(take 167)"
# A local copy that lacks the remote's last commit: work went on somewhere else.
git -C "$tmp/repo" -c user.name=t -c user.email=t commit -q --allow-empty -m 'Pushed work'
pushed=$(git -C "$tmp/repo" rev-parse HEAD)
git -C "$tmp/repo" -c user.name=t -c user.email=t commit -q --allow-empty -m 'Work not pushed yet'
git -C "$tmp/repo" branch fix/167-architecture-lens-exit2
git -C "$tmp/repo" branch fix/153-worktree-branch-owner
check 'take-in-check.sh on an issue whose local branch lacks the remote commit' \
  "$(printf '%s\nask where #167\nexit 1' "$yours167")" "$(take 167)"
# The local copy has the remote's last commit, and more: the work continues here.
answer ".linkedBranches.nodes[0].ref.target.oid = \"$pushed\"" .data.repository.issue take-in-167.json
check 'take-in-check.sh continues an issue whose branch is on this computer' \
  "$(printf '%s\ncontinue #167 on fix/167-architecture-lens-exit2' "$yours167")" "$(take 167)"
answer ".linkedBranches.nodes[0].ref.target.oid = \"$pushed\" | .labels.nodes = [{name: \"in progress\"}]" \
  .data.repository.issue take-in-167.json
check 'take-in-check.sh continues an issue in progress whose branch is on this computer' \
  "$(printf '#167: assigned to you\n#167: label in progress\n%s\ncontinue #167 on fix/167-architecture-lens-exit2' \
    "$(sed 1d <<<"$yours167")")" "$(take 167)"
answer ".linkedBranches.nodes[0].ref.target.oid = \"$pushed\" | .assignees.nodes = []" .data.repository.issue take-in-167.json
check 'take-in-check.sh does not continue an issue that nobody is assigned to' "$(printf 'ask whose #167\nexit 1')" "$(take 167 | tail -2)"
answer ".linkedBranches.nodes[0].ref.target.oid = \"$pushed\" | .assignees.nodes = [] | .labels.nodes = [{name: \"in progress\"}]" \
  .data.repository.issue take-in-167.json
check 'take-in-check.sh does not continue an issue in progress that nobody is assigned to' "$(printf 'ask whose #167\nexit 1')" "$(take 167 | tail -2)"
answer ".linkedBranches.nodes[0].ref.target.oid = \"$pushed\"
  | .linkedBranches.nodes[0].ref.repository.nameWithOwner = \"someone/agent-skills\"" .data.repository.issue take-in-167.json
check 'take-in-check.sh does not continue on a branch of another repository' "$(printf 'ask where #167\nexit 1')" "$(take 167 | tail -2)"
# As recorded, #153 has your open pull request #181 and, so, no linked branch:
# the pull request's branch is the one the work continues on.
answer ".closedByPullRequestsReferences.nodes[0].headRefOid = \"$pushed\"" .data.repository.issue take-in-153.json
check 'take-in-check.sh continues an issue with your open pull request' \
  "$(printf '#153: assigned to you\n#153: PR #181 by you is open and closes it\ncontinue #153 on fix/153-worktree-branch-owner')" \
  "$(take 153)"
answer ".closedByPullRequestsReferences.nodes[0].headRefOid = \"$pushed\"
  | .assignees.nodes += [{login: \"someone\"}]" .data.repository.issue take-in-153.json
check 'take-in-check.sh does not continue an issue that someone else is assigned to' "$(printf 'wait #153\nexit 1')" "$(take 153 | tail -2)"
# Another account can have the login "you": the check compares logins.
answer ".closedByPullRequestsReferences.nodes[0].headRefOid = \"$pushed\"
  | .assignees.nodes = [{login: \"you\"}]" .data.repository.issue take-in-153.json
check 'take-in-check.sh does not continue an issue of the account "you"' "$(printf 'wait #153\nexit 1')" "$(take 153 | tail -2)"
# Two branches of yours, both here: which one holds the work is not sure.
answer "$(jq -c .data.repository.issue.linkedBranches "$fixtures/take-in-167.json") as \$linked
  | .closedByPullRequestsReferences.nodes[0].headRefOid = \"$pushed\"
  | .linkedBranches = \$linked | .linkedBranches.nodes[0].ref.target.oid = \"$pushed\"" \
  .data.repository.issue take-in-153.json
check 'take-in-check.sh does not continue an issue with two branches' "$(printf 'stop #153\nexit 1')" "$(take 153 | tail -2)"
# Your pull request with no copy of its branch here, and one from a fork of
# yours: the work has a pull request, and it does not continue here.
for edit in . '.closedByPullRequestsReferences.nodes[0].headRepository.nameWithOwner = "kalinichenko88/fork"'; do
  answer "$edit" .data.repository.issue take-in-153.json
  check "take-in-check.sh on an issue with your pull request elsewhere: $edit" \
    "$(printf '#153: assigned to you\n#153: PR #181 by you is open and closes it\nstop #153\nexit 1')" "$(take 153)"
done
answer '.state = "CLOSED"' .data.repository.issue take-in-20.json
check 'take-in-check.sh on a closed issue' "$(printf '#20: closed\nwait #20\nexit 1')" "$(take 20)"
check 'take-in-check.sh on an issue of another repository' \
  "$(printf '#179 is in octo-org/octo-repo, and this checkout is kalinichenko88/agent-skills\nstop #179\nexit 1')" \
  "$(take https://github.com/octo-org/octo-repo/issues/179)"

# closes.sh says what a pull request closes, and removes each link that no
# line of its description gives. closes-21.json is PR #21's answer, with its
# link to #14 and a description that closes #14 with a keyword. $partof, the
# description of a Part of PR in a private tracker rewritten, puts the number
# before the word: it closes nothing. Its last line is PR #15's, with #14 for
# #13: the keyword is before #11 only.
refs=.data.repository.pullRequest.closingIssuesReferences.nodes
body=.data.repository.pullRequest.body
partof=$'Part of #14\n\nThe scaffold only. The service is made after the merge; then #14 closes.
Closes #11. #14 did the first half: it left out the bodies of label-only bug and debt issues.'
closes11='Closes #11. #14 did the first half: it left out the bodies of label-only bug and debt issues.'
pr21=$(jq -r .data.repository.pullRequest.id "$fixtures/closes-21.json")
i14=$(jq -r "${refs}[0].id" "$fixtures/closes-21.json")
here=$(jq -c "${refs}[0].repository" "$fixtures/closes-21.json")
# pull <description> <links>: PR #21's answer, with the description, and with
# the links that the jq filter makes of its link to #14.
pull() { jq --arg b "$1" "$body = \$b | $refs |= ($2)" "$fixtures/closes-21.json" >"$tmp/graphql.json"; : >"$tmp/calls"; }
# i <n>: one more link, to issue n of this repository.
i() { echo "[{id: \"I_$1\", number: $1, repository: $here}]"; }
closes() { bash "$scripts/closes.sh" 21 2>&1 || echo "exit $?"; }
removed() { grep 'removeCloseIssueReferences' "$tmp/calls" | grep -oE 'pr=[^ ]+ -f issue=[^ ]+' || true; }
cp "$fixtures/closes-21.json" "$tmp/graphql.json"
: >"$tmp/calls"
check 'closes.sh gives an issue with the line that closes it' 'PR #21 closes #14: Closes #14.' "$(closes)"
check 'closes.sh removes no link that a line gives' '' "$(removed)"
pull 'Closes #14.' .
closes >/dev/null
check 'closes.sh waits once when GitHub lists each issue of the description' 1 "$(grep -c '^sleep ' "$tmp/calls")"
pull "$partof" ". + $(i 11) + $(i 5)"
check 'closes.sh says what it removed, and what the merge still closes' "$(printf '%s\n' \
  'PR #21 no longer closes #14: its description has no "Closes #14"' "PR #21 closes #11: $closes11" \
  'PR #21 no longer closes #5: its description has no "Closes #5"')" "$(closes)"
check 'closes.sh removes each link that no line gives' "$(printf 'pr=%s -f issue=%s\npr=%s -f issue=I_5' "$pr21" "$i14" "$pr21")" "$(removed)"
pull 'The scaffold only.' '[]'
check 'closes.sh on a pull request that closes nothing' 'PR #21 closes no issue' "$(closes)"
# #1 is not #14, and the number of an issue is not one of another repository.
pull 'Closes #14.' "$(i 1) + [{id: \"I_other\", number: 14, repository: {nameWithOwner: \"octo/repo\"}}]"
out=$(closes)
check 'closes.sh takes #14 for #14 of this repository alone' "$(printf 'pr=%s -f issue=I_1\npr=%s -f issue=I_other' "$pr21" "$pr21")" "$(removed)"
case $out in *"PR #21 does not close #14 on GitHub's list, as while it merges into a branch that is not the default one, though a line has a closing word: Closes #14."*) ;;
  *) fail 'closes.sh names a line whose issue GitHub does not list' "$out" ;;
esac
# Each form of a keyword that GitHub takes, and an issue of another repository.
for kw in 'Fixes #14' 'fixed: #14' 'fix #14' 'RESOLVES #14' 'resolved #14' 'resolve #14' 'Closes GH-14' 'This does not close #14, but it helps.' \
  "Closes $(jq -r .nameWithOwner <<<"$here")#14" "Closes https://github.com/$(jq -r .nameWithOwner <<<"$here")/issues/14"; do
  pull "$kw" .
  check "closes.sh takes \"$kw\" as a closing line" "PR #21 closes #14: $kw" "$(closes)"
done
pull 'Closes octo/repo.js#3' '[{id: "I_js", number: 3, repository: {nameWithOwner: "octo/repo.js"}}]'
check 'closes.sh gives an issue of another repository by its name' 'PR #21 closes octo/repo.js#3: Closes octo/repo.js#3' "$(closes)"
# A merge closes the issue from a keyword whatever the script removes, as the
# merge of that private PR did (#383): so a Part of it is an error, with its
# link and, after an earlier removal, without it.
both="$partof"$'\n\nThen check the host, and close #14.'
for links in ". + $(i 11)" "$(i 11)"; do
  pull "$both" "$links"
  out=$(closes)
  case $out in *'PR #21 closes #14 with a closing word, and its description says Part of #14: Then check the host, and close #14.'*$'\nexit 1') ;;
    *) fail 'closes.sh stops on a Part of issue that a line closes' "$out" ;;
  esac
  case $out in *'then #14 closes'*) fail 'closes.sh names a line with no keyword before #14' "$out" ;; esac
  check 'closes.sh removes no link that a line gives to a Part of issue' '' "$(removed)"
done
pull $'Part of: #14\n\nThen close #14.' .
out=$(closes)
case $out in *'PR #21 closes #14 with a closing word, and its description says Part of #14: Then close #14.'*) ;;
  *) fail 'closes.sh takes "Part of: #14" as a Part of' "$out" ;;
esac
# #1 is not #14.
pull $'Part of #14.\n\nCloses #1.' "$(i 1)"
check 'closes.sh takes a Part of for its own number alone' 'PR #21 closes #1: Closes #1.' "$(closes)"
pull "$partof" ". + $(i 11)"
out=$(DRY_RUN=1 closes)
case $out in "dry run: gh api graphql --silent -f pr=$pr21 -f issue=$i14 "*) ;;
  *) fail 'closes.sh prints its write in a dry run' "$out" ;;
esac
check 'closes.sh writes nothing in a dry run' '' "$(removed)"
FAKE_FAIL=closingIssuesReferences bash "$scripts/closes.sh" 21 >/dev/null 2>&1 &&
  fail 'closes.sh exits 0 when it cannot read the links'
check 'closes.sh writes nothing when it cannot read the links' '' "$(removed)"
FAKE_FAIL=removeCloseIssueReferences bash "$scripts/closes.sh" 21 >/dev/null 2>&1 &&
  fail 'closes.sh exits 0 when the removal fails'
for bad in '' abc '21 14'; do
  # shellcheck disable=SC2086 # the words are the arguments
  bash "$scripts/closes.sh" $bad >/dev/null 2>&1 && fail "closes.sh takes the call '$bad'"
done
# GitHub adds a linked branch's link about a second after the pull request
# opens, as the timelines of #16 and #22 show, and the link of a new keyword a
# second after the edit (#385): closes.sh reads again.
pull 'Part of #14' .
cp "$tmp/graphql.json" "$tmp/graphql.next.json"
pull 'Part of #14' '[]'
check 'closes.sh waits for the link of a branch' \
  $'PR #21 no longer closes #14: its description has no "Closes #14"\nPR #21 closes no issue' "$(closes)"
pull 'Closes #14.' .
cp "$tmp/graphql.json" "$tmp/graphql.next.json"
pull 'Closes #14.' '[]'
check 'closes.sh waits for the link of a new keyword' 'PR #21 closes #14: Closes #14.' "$(closes)"
# So it does for each form of the number.
for kw in "Closes $(jq -r .nameWithOwner <<<"$here")#14" "Closes https://github.com/$(jq -r .nameWithOwner <<<"$here")/issues/14"; do
  pull "$kw" .
  cp "$tmp/graphql.json" "$tmp/graphql.next.json"
  pull "$kw" '[]'
  check "closes.sh waits for the link of \"$kw\"" "PR #21 closes #14: $kw" "$(closes)"
done
# Words of seven descriptions of this repository: they are no Part of line.
pull $'This is the last part of #14.\n\nCloses #14.' .
check 'closes.sh takes "the last part of #14" as prose' 'PR #21 closes #14: Closes #14.' "$(closes)"
# Its link still closes the issue, so the script waits for it.
pull 'This is part of #14.' .
cp "$tmp/graphql.json" "$tmp/graphql.next.json"
pull 'This is part of #14.' '[]'
check 'closes.sh waits for the link of an issue after "part of"' \
  $'PR #21 no longer closes #14: its description has no "Closes #14"\nPR #21 closes no issue' "$(closes)"
pull 'Part of #14' '[]'
check 'closes.sh on a Part of issue with no link' 'PR #21 closes no issue' "$(closes)"
check 'closes.sh reads four times at most' 4 "$(grep -c '^sleep ' "$tmp/calls")"

# pr-people.sh on cli/cli#15267 as recorded: opened by BagToad, no assignee,
# a request of babakks, reviews of a bot and of niik. The fake gh is
# logged in as kalinichenko88. people <jq filter> sets the pull request.
people() { jq "$1" "$fixtures/pr-view-15267.json" >"$tmp/pr.json"; : >"$tmp/calls"; }
edits() { bash "$scripts/pr-people.sh" "$@" >/dev/null || echo "exit $?"; writes; }
me='{"__typename": "User", "login": "kalinichenko88"}'
people .
check 'pr-people.sh adds the person as a reviewer of someone else'\''s pull request' \
  'pr edit 15267 --add-reviewer kalinichenko88' "$(edits 15267)"
people .
check 'pr-people.sh merge also assigns the author of a pull request with no assignee' \
  'pr edit 15267 --add-reviewer kalinichenko88 --add-assignee BagToad' "$(edits 15267 merge)"
check 'pr-people.sh says what it added' 'PR 15267: added kalinichenko88 as a reviewer and BagToad as its assignee' \
  "$(bash "$scripts/pr-people.sh" 15267 merge)"
people ".reviewRequests += [$me]"
check 'pr-people.sh does not request the person again' \
  'pr edit 15267 --add-assignee BagToad' "$(edits 15267 merge)"
people '.latestReviews += [{"author": {"login": "kalinichenko88"}, "state": "APPROVED"}]'
check 'pr-people.sh takes a review that the person sent as being a reviewer' '' "$(edits 15267)"
people '.assignees = [{"login": "niik"}]'
check 'pr-people.sh merge keeps an assignee that is there' \
  'pr edit 15267 --add-reviewer kalinichenko88' "$(edits 15267 merge)"
people '.author = {"is_bot": true, "login": "app/dependabot"}'
out=$(bash "$scripts/pr-people.sh" 15267 merge)
check 'pr-people.sh merge assigns no bot' 'pr edit 15267 --add-reviewer kalinichenko88' "$(writes)"
case $out in *'app/dependabot is a bot'*) ;; *) fail 'pr-people.sh says that a bot gets no assignee' "$out" ;; esac
people '.author.login = "kalinichenko88"'
check 'pr-people.sh changes nothing on the person'\''s own pull request' \
  'PR 15267 is yours: nothing to do' "$(bash "$scripts/pr-people.sh" 15267 merge)"
check 'pr-people.sh writes nothing on the person'\''s own pull request' '' "$(writes)"
people ".reviewRequests += [$me] | .assignees = [{\"login\": \"niik\"}]"
check 'pr-people.sh says when nothing is to do' 'PR 15267: nothing to do' "$(bash "$scripts/pr-people.sh" 15267 merge)"
check 'pr-people.sh writes nothing when nothing is to do' '' "$(writes)"
people .
check 'pr-people.sh takes the pull request as its URL' \
  'pr edit https://github.com/cli/cli/pull/15267 --add-reviewer kalinichenko88' \
  "$(edits https://github.com/cli/cli/pull/15267)"
people .
check 'pr-people.sh takes the URL of a tab of the pull request, as gh does' \
  'pr edit https://github.com/cli/cli/pull/15267/files --add-reviewer kalinichenko88' \
  "$(edits https://github.com/cli/cli/pull/15267/files)"
people .
check 'pr-people.sh with DRY_RUN=1 prints its write' 'dry run: gh pr edit 15267 --add-reviewer kalinichenko88' \
  "$(DRY_RUN=1 bash "$scripts/pr-people.sh" 15267)"
check 'pr-people.sh with DRY_RUN=1 runs no write' '' "$(writes)"
people .
FAKE_FAIL='pr edit' bash "$scripts/pr-people.sh" 15267 >/dev/null 2>&1 && fail 'pr-people.sh exits 0 when the edit fails'
# gh pr view and gh pr edit take an empty selector as the pull request of
# the current branch, and an option as an option: the script refuses both.
refused() {
  local rc=0
  : >"$tmp/calls"
  bash "$scripts/pr-people.sh" "$@" >/dev/null 2>&1 || rc=$?
  check "pr-people.sh refuses '$*'" 2 "$rc"
  check "pr-people.sh writes nothing for '$*'" '' "$(writes)"
}
refused 15267 close
refused ''
refused '#'
refused --help
refused 15267 ''

echo 'github_scripts_test: ok'
