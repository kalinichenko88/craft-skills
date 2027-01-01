#!/usr/bin/env bash
# Merges a pull request as one squash commit, when its checks pass, and deletes
# its branch. It ends with "PR #<n> is merged", with "PR #<n> is not merged"
# and the reason, after which the person decides, or with what to do before the
# next run.
#
#   merge.sh <pr> <commit> <subject file> <body file> [--anyway | --admin | --auto]
#
# <commit> is the last commit that the person said yes to. The script merges no
# other one: a commit pushed after that, as by the author of a pull request
# from a fork, has no review.
#
# Each file holds a text of the squash commit. A closing keyword before an
# issue's number in one of them closes that issue, and no list of the pull
# request shows it, so the script refuses it.
#
# The options are words of the person, and each one merges with no look at the
# checks: --anyway after a check that did not pass; --admin and --auto are
# those of gh pr merge, past a rule of the repository, and when its rules hold.
#
# The steps:
# 1. pr-people.sh <pr> merge, whose failure stops nothing.
# 2. checks.sh <pr>, which waits for the checks.
# 3. The merge, with no --delete-branch of gh: that flag closes each open pull
#    request that merges into the branch (#626), can remove a linked worktree
#    with its ignored files (#642), and looks at no commit that it deletes.
# 4. The branch on GitHub, when it is still at the merged commit. The open pull
#    requests that merge into it get the base of this one, and then it goes.
# 5. The local branch, when it is at the merged commit too. The checkout that
#    holds it goes to the base first. In a linked worktree it stays: Cleanup in
#    merge.md decides on both.
#
# A branch that other work uses stays, here and on GitHub: the default branch
# and a protected one, as in a merge of main into a release, and a branch of a
# fork, whose author chose the name.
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
{ [ $# -eq 4 ] || [ $# -eq 5 ]; } && [[ ${1#\#} =~ ^[0-9]+$ ]] && [[ $2 =~ ^[0-9a-f]{7,40}$ ]] && [ -s "$3" ] && [ -s "$4" ] || usage
pr=${1#\#} commit=$2 subject=$(cat "$3") body=$(cat "$4") word=${5:-}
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

look || { echo "PR #$pr could not be read: gh gives the error above"; exit 1; }
case $state in
  OPEN)
    [[ $oid == "$commit"* ]] || stop "its last commit is $oid, and not $commit. Nobody said yes to what came after it"
    bash "$(dirname "$0")/pr-people.sh" "$pr" merge || echo "warning: pr-people.sh failed on PR #$pr, and the merge goes on"
    [ -n "$word" ] || why=$(bash "$(dirname "$0")/checks.sh" "$pr") || stop "$why"
    flags=()
    case $word in --admin | --auto) flags=("$word") ;; esac
    rc=0
    run gh pr merge "$pr" --squash --match-head-commit "$oid" --subject "$subject" --body "$body" ${flags[@]+"${flags[@]}"} || rc=$?
    if [ "${DRY_RUN:-}" = 1 ]; then state=MERGED; else
      look || { echo "The merge of PR #$pr ran, with no answer on its result: run merge.sh again."; exit 1; }
    fi
    [ "$state$rc" != OPEN0 ] || stop 'GitHub merges it later, when the rules of the repository hold, and a new run after that does the rest'
    [ "$state" = MERGED ] || stop 'gh gives the reason above'
    ;;
  MERGED) ;;
  *) stop "it is $state" ;;
esac

# shared: other work uses the branch, or the two reads that tell it failed.
shared() {
  local default
  default=$(gh api 'repos/{owner}/{repo}' --jq .default_branch) && [ "$branch" != "$default" ] &&
    [ "$(gh api "repos/{owner}/{repo}/branches/$branch" --jq .protected)" = false ] || return 0
  return 1
}
own=''
if [ "$fork" != false ]; then
  echo "The branch $branch is in a fork: it stays"
elif ! at=$(git ls-remote --heads origin "refs/heads/$branch" | cut -f1); then
  echo "warning: origin could not be read: the branch $branch can still be on GitHub"
elif [ -n "$at" ] && shared; then
  echo "warning: the branch $branch stays, here and on GitHub: it is the default branch or a protected one, or gh could not tell"
else
  own=1
  # A branch that is gone: GitHub gave the pull requests on it their new base.
  if [ -n "$at" ] && [ "$at" != "$oid" ]; then
    echo "warning: the branch $branch stays on GitHub: it is at $at, and the merge took $oid"
  elif [ -n "$at" ]; then
    waits=''
    if on_top=$(gh pr list --base "$branch" --state open --limit 1000 --json number --jq '.[].number'); then
      for n in $on_top; do
        if run gh pr edit "$n" --base "$base" </dev/null; then echo "PR #$n merges into $base now"; else waits+=" #$n"; fi
      done
    else
      waits=' (their list could not be read)'
    fi
    if [ -n "$waits" ]; then
      echo "warning: the branch $branch stays on GitHub: open pull requests merge into it, and each one needs the base $base first:$waits"
    else
      # The lease: git deletes no commit that came after the look at it.
      run git push -q --force-with-lease="refs/heads/$branch:$oid" origin ":refs/heads/$branch" ||
        echo "warning: the branch $branch stays on GitHub: git could not delete it"
    fi
  fi
fi

if [ -n "$own" ] && tip=$(git rev-parse -q --verify "refs/heads/$branch"); then
  path=$(git for-each-ref --format='%(refname) %(worktreepath)' "refs/heads/$branch" |
    awk -v r="refs/heads/$branch " 'index($0, r) == 1 { print substr($0, length(r) + 1) }')
  main=$(git worktree list --porcelain | sed -n '1s/^worktree //p')
  if [ "$path" = "$main" ] || [ -z "$path" ]; then
    if [ "$tip" != "$oid" ]; then
      echo "warning: the local branch $branch stays: it is at $tip, and the merge took $oid"
    elif { [ -z "$path" ] || run git -C "$path" switch -q "$base"; } && run git branch -q -D "$branch"; then
      [ -z "$path" ] || run git -C "$path" pull -q --ff-only origin "$base" || echo "warning: $path is on $base, without the merge: git could not pull"
    else
      echo "warning: the local branch $branch stays: git gives the error above"
    fi
  fi
fi
echo "PR #$pr is merged"
