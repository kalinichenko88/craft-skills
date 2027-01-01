#!/usr/bin/env bash
# Says whether an issue can be taken into work: prints each sign of work on it,
# if any, and a verdict as its last line. It only reads. take-in.md says what
# to do at each verdict:
#
#   take-in-check.sh <n or URL>
#
#   take #<n>                  no sign: exit 0
#   continue #<n> on <branch>  each sign is your own work on this computer: exit 0
#   wait #<n>                  it is closed, or someone else has it
#   stop #<n>                  your pull request has the work, or the issue is in
#                              another repository than this checkout's
#   ask whose #<n>             a branch or the label in progress, and nobody is
#                              assigned
#   ask where #<n>             the same, and it is assigned to you
#
# The last four exit 1, and the first of them that holds is the verdict. An
# error has no verdict.
#
# The signs: an issue in another repository than this checkout's, a closed
# issue, an assignee, the label in progress, a linked branch, and an open pull
# request that closes the issue. Your own login prints as "you": another
# session of yours, on this computer or on another one, can work on the issue.
# Your own assignee alone is no sign: an assignee says who may take the
# issue, not that its work runs.
#
# The work is your own on this computer when the issue is assigned to you, and
# its one branch, linked or the branch of your open pull request, is a local
# branch here that has the branch's last commit on GitHub.
#
# Needs only bash, gh and git: every filter is gh's own --jq.

set -euo pipefail

[ $# -eq 1 ] || {
  sed -n "s/^#   ${0##*/}/usage: ${0##*/}/p" "$0" >&2
  exit 2
}
repo=$(gh api 'repos/{owner}/{repo}' --jq .full_name)
shopt -s nocasematch # GitHub's owner and repository names ignore case

case $1 in
  http*/issues/*)
    there=${1#*://*/}
    there=${there%%/issues/*}
    n=${1##*/issues/}
    n=${n%%[!0-9]*}
    if [[ $there != "$repo" ]]; then
      echo "#$n is in $there, and this checkout is $repo"
      echo "stop #$n"
      exit 1
    fi
    ;;
  *) n=${1#\#} ;;
esac
case $n in '' | *[!0-9]*)
  echo "take-in-check.sh: not an issue number or URL: $1" >&2
  exit 2
  ;;
esac

# Each line is a sign, a tab, and what it says: "wait", as at someone else's
# name; "you", at your assignee; "label"; or "branch" or "pr", your pull request,
# each with the name of the branch and its last commit on GitHub when it is in
# this repository. When a pull request opens, GitHub moves the branch's link to
# it, so the branch of your open pull request counts as the issue's branch.
# shellcheck disable=SC2016 # GraphQL and jq, not shell
signs=$(gh api graphql -f owner="${repo%/*}" -f name="${repo#*/}" -F n="$n" -f query='
  query($owner: String!, $name: String!, $n: Int!) {
    viewer { login }
    repository(owner: $owner, name: $name) {
      nameWithOwner
      defaultBranchRef { name }
      issue(number: $n) {
        state
        assignees(first: 10) { nodes { login } }
        labels(first: 20) { nodes { name } }
        linkedBranches(first: 10) { nodes { ref {
          name
          repository { nameWithOwner }
          target { oid ... on Commit { committedDate } }
          compare(headRef: "HEAD") { behindBy }
        } } }
        closedByPullRequestsReferences(first: 10) { nodes {
          number state author { login }
          headRefName headRefOid headRepository { nameWithOwner }
        } }
      }
    }
  }' --jq '.data.viewer.login as $me | .data.repository.nameWithOwner as $repo
    | .data.repository.defaultBranchRef.name as $main
    | def who: if . == $me then "you" else . // "ghost" end;
    .data.repository.issue
    | [ (select(.state != "OPEN") | "closed\twait"),
      (.assignees.nodes[] | "assigned to \(.login | who)\t\(if .login == $me then "you" else "wait" end)"),
      (select(any(.labels.nodes[]; .name | ascii_downcase == "in progress")) | "label in progress\tlabel"),
      (.linkedBranches.nodes[].ref
        | "branch \(.name), \(.compare.behindBy) commits ahead of \($main), last commit \(.target.committedDate)\t"
          + (if .repository.nameWithOwner == $repo then "branch\t\(.name)\t\(.target.oid)" else "branch" end)),
      (.closedByPullRequestsReferences.nodes[] | select(.state == "OPEN")
        | "PR #\(.number) by \(.author.login | who) is open and closes it\t"
          + (if .author.login != $me then "wait" elif .headRepository.nameWithOwner == $repo
            then "pr\t\(.headRefName)\t\(.headRefOid)" else "pr" end)) ]
    | if . == ["assigned to you\tyou"] then empty else .[] end')

if [ -z "$signs" ]; then
  echo "take #$n"
  exit 0
fi
# here stays 1 while the signs name one branch whose local copy has its last
# commit on GitHub: no other session pushed to it since.
wait='' yours='' pr='' branch='' here=1
while IFS=$'\t' read -r sign kind name oid; do
  echo "#$n: $sign"
  case $kind in
    wait) wait=1 ;;
    you) yours=1 ;;
    branch | pr)
      [ "$kind" = branch ] || pr=1
      [ -z "$branch" ] || [ "$branch" = "$name" ] || here=''
      branch=$name
      git merge-base --is-ancestor "$oid" "refs/heads/$name" 2>/dev/null || here=''
      ;;
  esac
done <<<"$signs"
if [ -n "$wait" ]; then
  echo "wait #$n"
elif [ -n "$yours" ] && [ -n "$branch" ] && [ -n "$here" ]; then
  echo "continue #$n on $branch"
  exit 0
elif [ -n "$pr" ]; then
  echo "stop #$n"
elif [ -n "$yours" ]; then
  echo "ask where #$n"
else
  echo "ask whose #$n"
fi
exit 1
