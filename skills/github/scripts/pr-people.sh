#!/usr/bin/env bash
# Shows the person on a pull request that someone else opened: adds the
# person as a reviewer, unless a review request or a review of theirs is
# there already; with merge, also assigns the pull request's author when
# nobody is assigned and the author is no bot: GitHub refuses most bots, as
# dependabot: gh still sends the reviewer, but exits with the refusal.
# The person's own pull request is left as it is. A failure of gh, as for no
# write access, exits non-zero with its error.
#
#   pr-people.sh <pr> [merge]
#
# <pr> is a number or the pull request's URL.
# DRY_RUN=1 prints the command that would write, and runs none.
# Needs only bash and gh: every filter is gh's own --jq.

set -euo pipefail

# gh takes an empty selector as the pull request of the current branch, and
# an option as an option: only a number or a pull request's URL passes.
pull='^([0-9]+|https://[^ ]+/pull/[0-9]+)$'
[ $# -ge 1 ] && [ $# -le 2 ] && [ "${2:-merge}" = merge ] && [[ ${1#\#} =~ $pull ]] || {
  sed -n "s/^#   ${0##*/}/usage: ${0##*/}/p" "$0" >&2
  exit 2
}
pr=${1#\#} merge=${2:-}

me=$(gh api user --jq .login)
# One tab-separated line: the author's login, whether it is a bot, the count
# of assignees, and yes when the person is a requested reviewer or sent a
# review.
# shellcheck disable=SC2016 # jq, not shell
line=$(ME=$me gh pr view "$pr" --json author,assignees,reviewRequests,latestReviews --jq '
  [.author.login, .author.is_bot, (.assignees | length),
   (if any((.reviewRequests[] | .login), (.latestReviews[] | .author.login); . == $ENV.ME)
    then "yes" else "no" end)] | @tsv')
IFS=$'\t' read -r author bot assigned here <<<"$line"

[ "$author" != "$me" ] || { echo "PR $pr is yours: nothing to do"; exit 0; }

flags=() added=''
if [ "$here" != yes ]; then
  flags+=(--add-reviewer "$me") added="$me as a reviewer"
fi
if [ -n "$merge" ] && [ "$assigned" = 0 ]; then
  if [ "$bot" = true ]; then
    echo "PR $pr: its author $author is a bot, so it gets no assignee"
  else
    flags+=(--add-assignee "$author") added="${added:+$added and }$author as its assignee"
  fi
fi
[ -n "$added" ] || { echo "PR $pr: nothing to do"; exit 0; }

if [ "${DRY_RUN:-}" = 1 ]; then
  echo "dry run:$(printf ' %q' gh pr edit "$pr" "${flags[@]}")"
else
  gh pr edit "$pr" "${flags[@]}" >/dev/null
  echo "PR $pr: added $added"
fi
