#!/usr/bin/env bash
# Merges a pull request as one squash commit, when its checks pass, and deletes
# its branch on GitHub. It ends with "PR #<n> is merged", with "PR #<n> is not
# merged" and the reason, after which the person decides, or with what to do
# before the next run.
#
#   merge.sh <pr> <subject file> <body file> [--anyway | --admin | --auto]
#
# Each file holds a text of the commit. A closing keyword before an issue's
# number in one of them closes that issue, and no list of the pull request
# shows it, so the script refuses it.
#
# The options are words of the person, and each one merges with no look at the
# checks: --anyway after a check that did not pass; --admin and --auto are
# those of gh pr merge, past a rule of the repository, and when its rules hold.
#
# The steps:
# 1. pr-people.sh <pr> merge, whose failure stops nothing.
# 2. checks.sh <pr>, which waits for the checks.
# 3. The merge, of the commit that step 2 began with. gh's own --delete-branch
#    comes only with no linked worktree on the branch, where gh can remove that
#    worktree with its ignored files (#642), with no open pull request that
#    merges into the branch, which GitHub would close (#626), and with no
#    commit on the local branch that no remote has: gh deletes that branch with
#    no look at it.
# 4. The pull requests that merge into the branch get the base of this one.
# 5. The branch on GitHub goes, when it is still at the commit that was merged.
#    A branch of a fork stays, and so does one that step 4 could not free: its
#    author chose the name, and gh can delete a local branch of that name.
#
# A rerun on a merged pull request does steps 4 and 5.
#
# DRY_RUN=1 prints the commands that would write, and runs none.
# Needs only bash, gh, git and awk: every filter is gh's own --jq.

set -euo pipefail

usage() {
  sed -n "s/^#   ${0##*/}/usage: ${0##*/}/p" "$0" >&2
  exit 2
}
{ [ $# -eq 3 ] || [ $# -eq 4 ]; } && [[ ${1#\#} =~ ^[0-9]+$ ]] && [ -s "$2" ] && [ -s "$3" ] || usage
pr=${1#\#} subject=$(cat "$2") body=$(cat "$3") word=${4:-}
case $word in '' | --anyway | --admin | --auto) ;; *) usage ;; esac

run() { if [ "${DRY_RUN:-}" = 1 ]; then echo "dry run:$(printf ' %q' "$@")"; else "$@"; fi; }
stop() { echo "PR #$pr is not merged: $1"; exit 1; }

case $subject in '' | *$'\n'*) echo 'The subject is one line: correct its file, and run merge.sh again.'; exit 1 ;; esac
if lines=$(printf '%s\n%s\n' "$subject" "$body" |
  grep -iE '(^|[^[:alnum:]_])(close[sd]?|fix(e[sd])?|resolve[sd]?):?[[:space:]]+([[:alnum:]_./-]*#[0-9]|GH-[0-9]|https?://[^[:space:]]+/issues/[0-9])'); then
  printf 'The commit would close an issue:\n%s\nWrite each of these lines without the closing word, and run merge.sh again.\n' "$lines"
  exit 1
fi

# look: sets state, fork, oid, base and branch, or fails. git allows no tab and
# no backslash in the name of a branch.
look() {
  local line
  line=$(gh pr view "$pr" --json state,isCrossRepository,headRefOid,baseRefName,headRefName \
    --jq '[.state, .isCrossRepository, .headRefOid, .baseRefName, .headRefName] | @tsv') || return 1
  IFS=$'\t' read -r state fork oid base branch <<<"$line"
}
onto() { gh pr list --base "$branch" --state open --limit 1000 --json number --jq '.[].number'; }

look || { echo "PR #$pr could not be read: gh gives the error above"; exit 1; }
path=$(git for-each-ref --format='%(refname) %(worktreepath)' "refs/heads/$branch" |
  awk -v r="refs/heads/$branch " 'index($0, r) == 1 { print substr($0, length(r) + 1) }')
linked=$path
[ "$path" != "$(git worktree list --porcelain | sed -n '1s/^worktree //p')" ] || linked=''
case $state in
  OPEN)
    bash "$(dirname "$0")/pr-people.sh" "$pr" merge || echo "warning: pr-people.sh failed on PR #$pr, and the merge goes on"
    [ -n "$word" ] || why=$(bash "$(dirname "$0")/checks.sh" "$pr") || stop "$why"
    flags=() dir=.
    case $word in --admin | --auto) flags+=("$word") ;; esac
    if [ "$fork" = false ] && [ -z "$linked" ]; then
      # gh moves the checkout that holds the branch to the base: run it there.
      dir=${path:-.}
      tip=$(git rev-parse -q --verify "refs/heads/$branch") || tip=$oid
      lost=''
      [ "$tip" = "$oid" ] || lost=$(git rev-list -n 1 "$tip" --not --remotes) || lost=$tip
      if [ -z "$lost" ] && on_top=$(onto) && [ -z "$on_top" ]; then flags+=(--delete-branch); fi
    fi
    # gh can fail after the merge, as on the local branch: the state decides.
    rc=0
    (cd "$dir" && run gh pr merge "$pr" --squash --match-head-commit "$oid" --subject "$subject" --body "$body" ${flags[@]+"${flags[@]}"}) || rc=$?
    if [ "${DRY_RUN:-}" = 1 ]; then state=MERGED; else
      look || { echo "PR #$pr: the merge ran, and then its state could not be read. Run merge.sh again."; exit 1; }
    fi
    [ "$state$rc" != OPEN0 ] || stop 'GitHub merges it later, when the rules of the repository hold, and a new run after that does the rest'
    [ "$state" = MERGED ] || stop 'gh gives the reason above'
    ;;
  MERGED) ;;
  *) stop "it is $state" ;;
esac

if [ "$fork" != false ]; then
  echo "The branch $branch is in a fork: it stays"
else
  waits=''
  if on_top=$(onto); then
    for n in $on_top; do
      if run gh pr edit "$n" --base "$base" </dev/null; then echo "PR #$n merges into $base now"; else waits+=" #$n"; fi
    done
  else
    waits=' (their list could not be read)'
  fi
  if [ -n "$waits" ]; then
    echo "warning: the branch $branch stays on GitHub: open pull requests merge into it, and each one needs the base $base first:$waits"
  elif ! at=$(git ls-remote --heads origin "refs/heads/$branch" | cut -f1); then
    echo "warning: origin could not be read: the branch $branch can still be on GitHub"
  elif [ -n "$at" ] && [ "$at" != "$oid" ]; then
    echo "warning: the branch $branch stays on GitHub: it is at $at, and the merge took $oid"
  elif [ -n "$at" ]; then
    run git push -q origin --delete "refs/heads/$branch" || echo "warning: the branch $branch stays on GitHub: git could not delete it"
  fi
fi
if [ -z "$linked" ] && [ "${DRY_RUN:-}" != 1 ] && git show-ref -q --verify "refs/heads/$branch"; then
  echo "warning: the local branch $branch stays"
fi
echo "PR #$pr is merged"
