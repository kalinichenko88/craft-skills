#!/usr/bin/env bash
# Runs next.sh of the roadmap skill against the fake gh of
# tests/roadmap_harness.sh, for the line that says how many lanes to give
# (#648): the setting craft.lanes less the lanes of the person that run.

# shellcheck disable=SC2016 # the single-quoted $ are jq's
set -eu

# shellcheck source=tests/roadmap_harness.sh
. "$(dirname "$0")/roadmap_harness.sh"

lanes() { bash "$scripts/next.sh" | grep '^lanes: '; }
me='.assignees.nodes = [{login: "kalinichenko88"}]'
label='.labels.nodes = [{name: "in progress"}]'
# branch <n> <name> [who]: issue n has the linked branch, and is assigned to
# the account of gh, or to who.
branch() { edit "$1" ".assignees.nodes = [{login: \"${3:-kalinichenko88}\"}] | $label | .linkedBranches.nodes = [{ref: {name: \"$2\"}}]"; }
# prs <filter>: the open pull requests are the recorded one, changed by each
# object of the jq array: n, who, closes.
prs() {
  jq ".data.repository.pullRequests.nodes |= (.[0] as \$t | [$1[] | . as \$p | \$t
    | .number = \$p.n | .author.login = (\$p.who // \"kalinichenko88\")
    | .closingIssuesReferences.nodes = [(\$p.closes // [])[] | {number: ., repository: {nameWithOwner: \"kalinichenko88/agent-skills\"}}]])" \
    "$fixtures/prs-1.json" >"$FAKE/prs-1.json"
}
start() {
  git config --unset-all craft.lanes || true
  reset
  mark M1
  put '19 20 21 22 23 24 25'
  prs '[]'
}

start
check 'no work runs: three lanes by default' 'lanes: give 3 (0 of 3 run)' "$(lanes)"
branch 19 fix/19-a
branch 20 fix/20-b
check 'the started lanes take their places' 'lanes: give 1 (2 of 3 run: #19, #20)' "$(lanes)"
branch 21 fix/21-c
check 'the number is reached' 'lanes: full, 3 of 3 run: #19, #20, #21; give 1, to start when fewer than 3 run' "$(lanes)"
branch 22 fix/22-d
check 'more lanes run than the number' 'lanes: full, 4 of 3 run: #19, #20, #21, #22; give 1, to start when fewer than 3 run' "$(lanes)"
git config craft.lanes 5
check 'another number' 'lanes: give 1 (4 of 5 run: #19, #20, #21, #22)' "$(lanes)"
git config craft.lanes 10
check 'a number of two digits' 'lanes: give 6 (4 of 10 run: #19, #20, #21, #22)' "$(lanes)"
git config craft.lanes max
check 'as many as the issues allow' 'lanes: give each that can run (max, 4 run: #19, #20, #21, #22)' "$(lanes)"
for bad in five 0 -1 2.5 ''; do
  git config craft.lanes "$bad"
  out=$(bash "$scripts/next.sh") || fail "next.sh stops at craft.lanes '$bad'"
  check "craft.lanes '$bad' gives a note" "note: craft.lanes is \"$bad\", not a number above 0 or max; 3 is taken" "$(grep '^note: craft' <<<"$out")"
  check "craft.lanes '$bad' gives 3" 'lanes: full, 4 of 3 run: #19, #20, #21, #22; give 1, to start when fewer than 3 run' "$(grep '^lanes: ' <<<"$out")"
done

# What is no lane of the person: the label with no branch, as on an issue that
# joins the work of another one; the branch of an issue of another person, or
# of nobody; the pull request of another person, also for an issue of the
# person. The login of the other person can start with the word you.
start
edit 19 "$me | $label"
branch 20 fix/20-b youssef
edit 21 "$label | .linkedBranches.nodes = [{ref: {name: \"fix/21-c\"}}]"
edit 22 "$me | $label | .closedByPullRequestsReferences.nodes = [{number: 91, state: \"OPEN\", author: {login: \"someone\"}}]"
prs '[{n: 90, who: "someone"}, {n: 91, who: "someone", closes: [22]}]'
check 'work that is no lane of the person' 'lanes: give 3 (0 of 3 run)' "$(lanes)"

# A pull request is one lane, with the two issues that it closes, and with none.
# An issue with two linked branches is two lanes, also when another person is
# assigned to it beside the person.
start
branch 19 fix/19-a
edit 20 ".assignees.nodes = [{login: \"someone\"}, {login: \"kalinichenko88\"}] | $label | .linkedBranches.nodes = [{ref: {name: \"fix/20-a\"}}, {ref: {name: \"fix/20-b\"}}]"
edit 21 "$me | $label | .closedByPullRequestsReferences.nodes = [{number: 92, state: \"OPEN\", author: {login: \"kalinichenko88\"}}]"
edit 22 "$me | $label | .closedByPullRequestsReferences.nodes = [{number: 92, state: \"OPEN\", author: {login: \"kalinichenko88\"}}]"
prs '[{n: 92, closes: [21, 22]}, {n: 93}]'
check 'a pull request with no issue shows its title' "PR #93 $(jq -r '.data.repository.pullRequests.nodes[0].title' "$fixtures/prs-1.json") by you: closes no open issue" \
  "$(bash "$scripts/next.sh" | grep '^PR #93 ')"
git config craft.lanes 9
check 'a branch or a pull request is one lane' 'lanes: give 4 (5 of 9 run: #19, #20, #20, #21 + #22, PR #93)' "$(lanes)"

# A track shows its first five tasks, as many as a larger number, and all of
# them with max. The overlap file holds the bugs and the secondary tasks shown,
# and every task of the main path.
start
put '1 2 3 4 5 6 7 11 12 13 14 15 16 17 21:M2 22:M2 23:M2 24:M2 25:M2 26:M2 27:M2'
for n in 11 12 13 14 15 16 17; do edit "$n" '.labels.nodes = [{name: "bug"}]'; done
# shown: how many tasks of the main path, of bugs and of secondary the script
# prints, then how many of each the overlap file holds.
shown() {
  local out file
  out=$(bash "$scripts/next.sh")
  file=$(sed -n 's/^overlap: \([^ ]*\) .*/\1/p' <<<"$out")
  awk '/^== / { s = $2 } /^#/ { c[s]++ } END { printf "%d %d %d, ", c["main"], c["bugs"], c["secondary"] }' <<<"$out"
  awk '/^==> #/ { c[/\[main path, /  ? "m" : /\[bugs, / ? "b" : "s"]++ } END { printf "%d %d %d", c["m"], c["b"], c["s"] }' <"$file"
}
check 'five of each by default' '5 5 5, 7 5 5' "$(shown)"
git config craft.lanes 2
check 'five of each with a smaller number' '5 5 5, 7 5 5' "$(shown)"
git config craft.lanes 6
check 'six of each with 6' '6 6 6, 7 6 6' "$(shown)"
git config craft.lanes max
check 'all of each with max' '7 7 7, 7 7 7' "$(shown)"
echo 'roadmap_limit_test: ok'
