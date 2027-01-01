#!/usr/bin/env bash
# Assigns an issue to you and puts the label in progress on it, checks out its
# branch in a worktree of its own (or, with --here, in the current checkout),
# links the branch to the issue (not with --local, below), and prints the path
# to work in as its last line. The label says that the work on the issue runs:
# an assignee alone does not. A repository with no such label gets it.
#
#   worktree.sh <n> <branch> [--here] [--local]
#   worktree.sh --no-issue <branch> [--here] [--local]
#
# An issue that someone else is assigned to and you are not, or one with a
# linked branch in this repository and no assignee, gets a warning instead: the
# issue or the branch can be someone else's. It is not assigned and gets no
# label, but a repository with no such label gets it all the same, so that the
# command of the warning works.
#
# A branch linked to the issue in this repository wins over a <branch> that is
# not linked there: the first such branch that gh lists. When every linked
# branch is in another repository, as a fork's, the script stops before it
# writes. So does a local <branch> on an issue with no linked branch: it can
# hold other work, so the script names the worktree that holds it, if one does,
# and its commits on no remote. A linked branch already checked out somewhere
# is worked on there. A session already in a worktree, as one started with
# claude --worktree or codex --worktree, checks the branch out where it is,
# unless that worktree holds other work: changes, or commits that the default
# branch of origin does not have. Then the branch gets a worktree of its own.
# --here checks it out where it is in any checkout, for "a branch only".
#
# --local takes the local <branch> as it is: take-in-check.sh printed
# "continue", or the person said that the branch holds this work. The script
# then reads no linked branch, does not stop on the local branch, and checks it
# out with git, not gh: the branch is there already, and nothing links it.
#
# --no-issue is for a change that no issue asks for: it reads, assigns and links
# no issue, and calls no gh. git makes the branch from the newest commit of the
# default branch of origin, on this machine only.
#
# DRY_RUN=1 prints the commands that would write, and runs none.
# Needs only bash, gh, git and awk.

set -euo pipefail

usage() {
  sed -n "s/^#   ${0##*/}/usage: ${0##*/}/p" "$0" >&2
  exit 2
}
{ [ $# -ge 2 ] && [ -n "$1" ] && [ -n "$2" ]; } || usage
n=$1 branch=$2 here='' keep=''
[ "$n" != --no-issue ] || n=''
shift 2
for flag; do
  case $flag in --here) here=1 ;; --local) keep=1 ;; *) usage ;; esac
done

run() { if [ "${DRY_RUN:-}" = 1 ]; then echo "dry run:$(printf ' %q' "$@")"; else "$@"; fi; }

# Without --branch-repo, gh makes a new branch of a linked branch's name in
# this repository, so only this repository's linked branches count. When every
# linked branch is in another repository, the script stops and the person
# decides.
list=''
[ -n "$keep" ] || [ -z "$n" ] || list=$(gh issue develop --list "$n")
linked=''
if [ -n "$list" ]; then
  repo=$(gh api 'repos/{owner}/{repo}' --jq .full_name)
  linked=$(awk -F'\t' -v r="/$repo/tree/" '{ s = r $1 } substr($2, length($2) - length(s) + 1) == s { print $1 }' <<<"$list")
  if [ -z "$linked" ]; then
    {
      echo "#$n is linked only to branches in another repository:"
      cut -f2 <<<"$list"
      echo 'The person decides. Another name stops the same way: this script goes on only when the issue has a linked branch in this repository, or no linked branch at all.'
    } >&2
    exit 1
  fi
fi
case $'\n'$linked$'\n' in
  *$'\n'"$branch"$'\n'* | $'\n\n') ;;
  *)
    branch=${linked%%$'\n'*}
    echo "#$n is linked to the branch $branch already: using it"
    ;;
esac

common=$(git rev-parse --path-format=absolute --git-common-dir)
path=$(git for-each-ref --format='%(refname) %(worktreepath)' "refs/heads/$branch" |
  awk -v r="refs/heads/$branch " 'index($0, r) == 1 { print substr($0, length(r) + 1) }')
# git keeps the path of a worktree whose folder is moved, deleted or on a disk
# that is not mounted. Its record holds the staged changes, so the person
# decides on it.
gone=''
if [ -n "$path" ] && [ "$(git -C "$path" rev-parse --path-format=absolute --git-common-dir --symbolic-full-name HEAD 2>/dev/null)" != "$common"$'\n'"refs/heads/$branch" ]; then
  gone="That worktree is not there. When it is moved: git worktree repair <its new path>. When it is deleted for good: git worktree remove $(printf %q "$path")"
fi
# A local branch of the name, on an issue with no linked branch, can be other
# work: a merged pull request's branch that stayed, in its worktree or not, or
# commits never pushed. gh would check its commits out as this work, and exit 0
# when it cannot fast-forward them, so the script stops before it writes.
if [ -z "$linked$keep" ] && git show-ref -q --verify "refs/heads/$branch"; then
  {
    echo "${n:+#$n has no linked branch, and }the local branch $branch exists: it can hold other work."
    [ -z "$path" ] || echo "It is checked out in $path.${gone:+ $gone}"
    echo "Its commits on no remote:"
    git log --oneline "refs/heads/$branch" --not --remotes
    if [ -n "$n" ]; then
      first='' after='' ignored=''
      case $path in
        '') ;;
        "$(git worktree list --porcelain | sed -n '1s/^worktree //p')") first=', after that checkout is on the default branch' ;;
        *)
          if [ -n "$gone" ]; then
            after=', after the step above for that worktree' first=$after
          else
            first=", after git worktree remove $(printf %q "$path"), never with --force: git refuses a worktree with changes, and the person decides on them"
            ignored=$(git -C "$path" status --short --ignored 2>/dev/null | sed -n 's/^!! //p' | paste -sd ' ' -) || true
          fi ;;
      esac
      echo 'The person decides between three ways:'
      echo '- Keep the branch, and run this script again with another name.'
      echo "- Delete the branch$first. Then run this script again with the same name.${ignored:+ git deletes the ignored files there with no word: $ignored}"
      echo "- When the branch holds this work, run this script again with --local$after: it takes the branch as it is."
    fi
  } >&2
  exit 1
fi
[ -z "$gone" ] || { echo "$branch is checked out in $path. $gone" >&2; exit 1; }

default_branch() {
  if [ -n "$n" ]; then
    gh repo view --json defaultBranchRef --jq .defaultBranchRef.name
  else
    git ls-remote --symref origin HEAD | awk '/^ref:/ { sub("refs/heads/", "", $2); print $2 }'
  fi
}
# A linked worktree with changes, or with commits that the default branch of
# origin does not have, holds other work, as another session's pull request:
# a switch there would move that work to this branch. The script reads it
# before its first write, as it reads the stops above.
if [ -z "$here$path" ] && [ "$(git rev-parse --path-format=absolute --git-dir)" != "$common" ]; then
  main=$(default_branch)
  if [ -z "$(git status --porcelain)" ] &&
    git merge-base --is-ancestor HEAD "refs/remotes/origin/$main" 2>/dev/null; then
    here=1
  fi
fi

if [ -n "$n" ]; then
  # An issue that someone else is assigned to and you are not is theirs, and so
  # is its linked branch. GitHub does not say whose a branch is: one linked while
  # nobody is assigned can be someone else's too. In both cases you decide, and
  # the script assigns nobody. take-in-check.sh stops on someone else's assignee,
  # so a take-in gets here with their issue only when the person says to go on.
  assignees=$(gh issue view "$n" --json assignees --jq '[.assignees[].login] | join(" ")')
  me=$(gh api user --jq .login)
  case " $assignees " in
    '  ') warning=${linked:+"#$n has a linked branch and nobody is assigned: it can be someone else's."} ;;
    *" $me "*) warning='' ;;
    *) warning="#$n is assigned to $assignees: it is theirs." ;;
  esac
  # The search of the labels matches more than the name, and a label's name has
  # no case on GitHub.
  label='in progress'
  have=$(gh label list --search "$label" --json name --jq ".[] | select(.name | ascii_downcase == \"$label\") | .name")
  [ -n "$have" ] || run gh label create "$label" --description 'The work on it runs' --color fbca04
  if [ -n "$warning" ]; then
    echo "warning: $warning"
    echo "It is not assigned to you. Ask the person whose the work is, unless they said it already. If it is someone else's: say so, wait, and push nothing to it. If it is yours: gh issue edit $n --add-assignee @me --add-label '$label'"
  else
    run gh issue edit "$n" --add-assignee @me --add-label "$label"
  fi
fi

if [ -n "$path" ]; then
  echo "$branch is checked out already"
  echo "$path"
  exit 0
fi

# A new branch with no issue tracks nothing: a push with no branch name cannot
# go to the default branch.
if [ -z "$n$keep" ]; then
  main=$(default_branch)
  [ -n "$main" ] || { echo 'origin names no default branch, as when it has no commit' >&2; exit 1; }
  run git fetch -q origin "+refs/heads/$main:refs/remotes/origin/$main"
fi

if [ -n "$here" ]; then
  if [ -n "$keep" ]; then
    run git switch "$branch"
  elif [ -z "$n" ]; then
    run git switch -q --no-track -c "$branch" "refs/remotes/origin/$main"
  else
    run gh issue develop "$n" --name "$branch" --checkout
  fi
  git rev-parse --show-toplevel
  exit 0
fi

# The main checkout is the first one that git lists.
path="$(git worktree list --porcelain | sed -n '1s/^worktree //p')/.claude/worktrees/$branch"
if [ -n "$keep" ]; then
  run git worktree add "$path" "$branch"
elif [ -z "$n" ]; then
  run git worktree add -q --no-track -b "$branch" "$path" "refs/remotes/origin/$main"
else
  run gh issue develop "$n" --name "$branch" --checkout --worktree "$path"
fi

# Keeps git add -A in the main checkout from recording the worktree as an
# embedded repository.
exclude=$common/info/exclude
if ! grep -qxF .claude/worktrees/ "$exclude" 2>/dev/null; then
  if [ "${DRY_RUN:-}" = 1 ]; then
    echo "dry run: echo .claude/worktrees/ >>$exclude"
  else
    mkdir -p "$common/info"
    echo .claude/worktrees/ >>"$exclude"
  fi
fi
echo "$path"
