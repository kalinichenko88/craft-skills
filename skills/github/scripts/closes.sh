#!/usr/bin/env bash
# Says which issues a pull request closes when it merges, each with the line of
# the description that closes it, and removes each other link to an issue. A
# link closes its issue whatever the description says: a pull request from a
# branch that worktree.sh linked to the issue gets one when it opens, and a
# person can make one by hand: see Pull requests in SKILL.md.
#
#   closes.sh <pr>
#
# Run it after gh pr create, and after each edit of the description. A closing
# keyword before #<n>, as "and close #<n>.", closes the issue on the merge also
# after its link is removed, and only an edit of the description removes the
# keyword (#383). So a line that closes an issue which the description calls
# "Part of #<n>" is an error: the script names the line, and exits 1. Only with
# its capital letter: "the last part of #<n>" is prose.
#
# DRY_RUN=1 prints the commands that would write, and runs none.
# Needs only bash, gh and awk: every filter of an answer is gh's own --jq.

set -euo pipefail

[ $# -eq 1 ] && [[ ${1#\#} =~ ^[0-9]+$ ]] || {
  sed -n "s/^#   ${0##*/}/usage: ${0##*/}/p" "$0" >&2
  exit 2
}
pr=${1#\#}

run() { if [ "${DRY_RUN:-}" = 1 ]; then echo "dry run:$(printf ' %q' "$@")"; else "$@"; fi; }

# One line for each thing, in fields that a tab separates:
#   line <issue> <text>        a line of the description that closes an issue
#   link <issue> <pr id> <id>  a link that no line of the description gives
#   late <issue> <text>        a line with a keyword for an issue of this
#                              repository that GitHub does not list
#   part <issue>               Part of an issue that the pull request closes
#   wait <issue>               Part of an issue that it does not close
closing() {
  # shellcheck disable=SC2016 # GraphQL and jq, not shell
  gh api graphql -F owner='{owner}' -F name='{repo}' -F pr="$pr" -f query='
    query($owner: String!, $name: String!, $pr: Int!) {
      repository(owner: $owner, name: $name) { nameWithOwner pullRequest(number: $pr) {
        id body closingIssuesReferences(first: 100) { nodes { id number repository { nameWithOwner } } }
      } }
    }' --jq '.data.repository | .nameWithOwner as $repo | .pullRequest | .id as $pr
      | ((.body // "") | split("\n") | map(rtrimstr("\r"))) as $lines
      | def closes($r): ($r | gsub("\\."; "\\.")) as $re | "(?i)\\b(?:close[sd]?|fix(?:e[sd])?|resolve[sd]?):?\\s+(?:"
          + (if $r == $repo then "(?:\($re))?#|GH-" else "\($re)#" end) + "|https?://[^/\\s]+/\($re)/issues/)";
      [.closingIssuesReferences.nodes[] | .repository.nameWithOwner as $r
        | {id, here: ($r == $repo), n: "\(.number)", name: "\(if $r == $repo then "" else $r end)#\(.number)",
          line: "\(closes($r))\(.number)\\b"}] as $issues
      | def listed($n): any($issues[]; .here and .n == $n);
      ($issues[] | . as $i | [$lines[] | select(test($i.line))] as $by
        | if $by == [] then "link\t\(.name)\t\($pr)\t\(.id)" else "line\t\($i.name)\t\($by[])" end),
      ($lines[] | . as $l | scan(closes($repo) + "([0-9]+)\\b") | .[0] as $n | select(listed($n) | not) | "late\t#\($n)\t\($l)"),
      ($lines[] | scan("\\bPart of:?\\s+#([0-9]+)\\b") | .[0] as $n | if listed($n) then "part\t#\($n)" else "wait\t#\($n)" end)'
}
# GitHub adds the link of a branch or of a new keyword about a second after the
# write, so the script waits before each read, and reads again, four times at
# most, while a link that the description speaks of is not there.
for _ in 1 2 3 4; do
  sleep 3
  out=$(closing)
  case $'\n'$out in *$'\nlate\t'* | *$'\nwait\t'*) ;; *) break ;; esac
done

part=$(awk -F'\t' '$1 == "part" || $1 == "wait" { printf " %s ", $2 }' <<<"$out")
none=1 rc=0
while IFS=$'\t' read -r kind issue text id; do
  case $kind in
    line | late)
      none=''
      case $part in
        *" $issue "*)
          rc=1
          echo "PR #$pr closes $issue with a closing word, and its description says Part of $issue: $text"
          ;;
        *)
          if [ "$kind" = line ]; then
            echo "PR #$pr closes $issue: $text"
          else
            echo "PR #$pr does not close $issue on GitHub's list, as while it merges into a branch that is not the default one, though a line has a closing word: $text"
          fi
          ;;
      esac
      ;;
    link)
      # shellcheck disable=SC2016 # GraphQL, not shell
      run gh api graphql --silent -f pr="$text" -f issue="$id" </dev/null \
        -f query='mutation($pr: ID!, $issue: ID!) { removeCloseIssueReferences(input: {issueId: $issue, pullRequestIds: [$pr]}) { clientMutationId } }'
      [ "${DRY_RUN:-}" = 1 ] || echo "PR #$pr no longer closes $issue: its description has no \"Closes $issue\""
      ;;
  esac
done <<<"$out"
[ -z "$none" ] || echo "PR #$pr closes no issue"
[ "$rc" = 0 ] || echo 'Write each of these lines without the closing word, then run closes.sh again.'
exit "$rc"
