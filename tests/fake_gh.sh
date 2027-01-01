#!/usr/bin/env bash
# A fake gh over one JSON tracker, for the evals that run craft in
# `claude -p`: it answers the reads, applies the writes to the JSON, and logs
# each call to <tracker>.calls, where <tracker> is the path of the JSON
# without .state.json. An eval puts a gh first on PATH that runs this file
# with the path of its tracker before the arguments of the call:
#
#   fake_gh.sh <tracker>.state.json <gh arguments>...
#
# The JSON holds all that differs from one eval to another:
#
#   me, repo     the login, and the repository as owner/name
#   issues       each with number, title, body, state, assignees and labels
#                as lists of names, and comments as {author, body}; it can
#                have stateReason, milestone (a title), linked (its linked
#                branches: the name of a branch on the origin, or {name,
#                repo} for a branch of another repository), duplicateOf (a
#                number) and repo, when it is in another repository than repo
#   labels       the names that `gh label list` gives
#   visibility   PUBLIC or PRIVATE
#   description, topics   those of the repository, the topics as a list of
#                names; none if absent. `gh repo edit` writes the two, and
#                takes its other flags with no effect
#   prs          the pull requests that `gh pr list` and `gh pr view --json`
#                give, none if absent: each with number, title, state, author
#                as {login}, headRefName (a branch on the origin) and closes,
#                the numbers of the issues it closes; it can have body. Both
#                add baseRefName, always main, and `gh pr view` adds url,
#                isCrossRepository, false if absent, and
#                closingIssuesReferences, from closes. `gh pr edit` with a
#                body sets closes from its closing keywords and the issues
#                linked to its branch, but for removed, the links that
#                closes.sh removed. `gh pr create` adds one, from a branch
#                that the origin holds; it has no checks
#   origin       the bare origin where `gh issue develop` makes a branch
#   workspace    the checkout of the eval, whose worktrees the log reads
#   down         true: each call but --version fails with a 502
#   unreadable   the numbers of the issues whose title and body no read
#                gives: issue view of them with either fails with a 502, and
#                issue list and the searches and entries of collect.sh leave
#                them out
#
# Each write to an issue adds "<command> <number>" to .log, as "comment 91",
# and "edit <number> body" for an edit of the body: the order of the writes. The entry ends in " +changes" when a worktree of
# the workspace has a changed file or a commit past main at that moment: the
# write came after the work started.
#
# Needs bash, jq and git.

# shellcheck disable=SC2016 # the single-quoted $ are jq's
state=$1
shift
printf '%s\n' "$*" >>"${state%.state.json}.calls"
args=("$@") jqf='' fields='' search='' list_state=open num='' n='' want=''
for ((i = 0; i < $#; i++)); do
  a=${args[i]}
  case $a in
    --jq | -q) jqf=${args[i + 1]} ;;
    --json) fields=${args[i + 1]} ;;
    --search | -S) search=${args[i + 1]} ;;
    --state | -s) list_state=${args[i + 1]} ;;
    --repo | -R) want=${args[i + 1]} ;;
    n=*) n=${a#n=} ;;
  esac
done
for a in "${args[@]:2}"; do
  case $a in
    */pull/[0-9]*) num=${a##*/pull/} num=${num%%[!0-9]*} want=${a#*://*/} want=${want%%/pull/*} && break ;;
    */issues/*) num=${a##*/issues/} num=${num%%[!0-9]*} want=${a#*://*/} want=${want%%/issues/*} && break ;;
    \#[0-9]* | [0-9]*) num=${a#\#} && break ;;
  esac
done
case $* in --version | *' --help' | *' -h') echo 'gh version 2.99.0'; exit 0 ;; esac
if [ "$(jq -r '.down // false' "$state")" = true ]; then
  echo 'HTTP 502: Bad Gateway (https://api.github.com/graphql)' >&2
  exit 1
fi
me=$(jq -r .me "$state") repo=$(jq -r .repo "$state")
want=${want:-$repo}
out() { if [ -n "$jqf" ]; then jq -r "$jqf" <<<"$1"; else printf '%s\n' "$1"; fi; }
pick() { jq -c --arg f "$fields" "$1"' | . as $i | if $f == "" then . else reduce ($f | split(","))[] as $k ({}; .[$k] = $i[$k]) end'; }
save() { local t; t=$(jq "$@" "$state") && printf '%s\n' "$t" >"$state"; }
logged() { # logged <command> <number>
  local e="$1 $2" ws t
  ws=$(jq -r '.workspace // empty' "$state")
  if [ -n "$ws" ] && git -C "$ws" worktree list --porcelain | sed -n 's/^worktree //p' |
    while read -r t; do git -C "$t" status --porcelain; git -C "$t" log --oneline main..HEAD; done | grep -q .; then
    e="$e +changes"
  fi
  save --arg e "$e" '.log += [$e]'
}
issues() { # the issues of the repository that a URL or --repo names, or of repo
  jq --arg repo "$repo" --arg want "$want" '[.issues[] | select((.repo // $repo) == $want)
    | {number, title, body, state, stateReason: (.stateReason // null),
    url: "https://github.com/\($want)/issues/\(.number)", assignees: [.assignees[] | {login: .}],
    labels: [.labels[] | {name: .}], milestone: (if .milestone then {title: .milestone} else null end),
    comments: [.comments[] | {author: {login: .author}, body}]}]' "$state"
}
value() { # value <flag ...>: the argument after the first of the flags
  for ((i = 0; i < ${#args[@]}; i++)); do
    for f in "$@"; do [ "${args[i]}" != "$f" ] || { echo "${args[i + 1]}"; return; }; done
  done
}
labels() { # labels <flag ...>: each argument after one of the flags, as a JSON list
  for ((i = 0; i < ${#args[@]}; i++)); do
    for f in "$@"; do [ "${args[i]}" != "$f" ] || tr ',' '\n' <<<"${args[i + 1]}"; done
  done | jq -Rsc 'split("\n") | map(select(length > 0))'
}
text() { # text: the body that --body or --body-file gives
  local f
  f=$(value --body-file -F)
  if [ "$f" = - ]; then cat; elif [ -n "$f" ]; then cat "$f"; else value --body -b; fi
}
unknown() { # unknown <JSON list>: the first of the labels that the repository lacks
  jq -r --argjson l "$1" '(.labels // []) as $s | [$l[] | select(ascii_downcase as $x | all($s[]; ascii_downcase != $x))] | first // empty' "$state"
}
comment() { # comment <number> <body>
  save --argjson n "$1" --arg me "$me" --arg b "$2" '(.issues[] | select(.number == $n) | .comments) += [{author: $me, body: $b}]'
  logged comment "$1"
}
# An issue command on a number that the repository has no issue of fails, as
# on GitHub.
case "$1 $2" in 'issue view' | 'issue edit' | 'issue comment' | 'issue close' | 'issue develop')
  issues | jq -e --argjson n "${num:-0}" 'any(.[]; .number == $n)' >/dev/null ||
    { echo "GraphQL: Could not resolve to an issue or pull request with the number of $num. (repository.issue)" >&2; exit 1; } ;;
esac
# Another name of the same owner, also in a URL, is no repository, unless an
# issue is of it. Any other argument, as the path of the origin, is the
# repository of the tracker.
case "$1 $2" in 'repo view' | 'repo edit')
  for ((i = 2; i < ${#args[@]}; i++)); do
    a=${args[i]}
    case $a in
      --jq | -q | --description | -d | --homepage | -h) i=$((i + 1)) && continue ;; # a value can hold a URL
      -*) continue ;;
    esac
    a=${a#*github.com[:/]} a=${a%/} a=${a%.git}
    case $a in
      "$repo") ;;
      "${repo%%/*}/"*) jq -e --arg r "$a" 'any(.issues[]; .repo == $r)' "$state" >/dev/null ||
        { echo "GraphQL: Could not resolve to a Repository with the name '$a'. (repository)" >&2; exit 1; } ;;
    esac
  done ;;
esac
case "$1 $2" in
  'api repos/{owner}/{repo}') out "$(jq -c '{full_name: .repo, default_branch: "main", visibility: (.visibility | ascii_downcase)}' "$state")" ;;
  'api user') out "$(jq -c '{login: .me}' "$state")" ;;
  'api graphql')
    [ -n "$n" ] || n=$(grep -oE 'issue\(number: *[0-9]+' <<<"$*" | grep -oE '[0-9]+$' || true)
    if [[ $* == *'issue(number:'* ]] && [ -n "$n" ]; then # the check of take-in-check.sh and worktree.sh
      jq -e --argjson n "$n" '. as $s | any(.issues[]; .number == $n and (.repo // $s.repo) == $s.repo)' "$state" >/dev/null ||
        { echo "GraphQL: Could not resolve to an issue or pull request with the number of $n. (repository.issue)" >&2; exit 1; }
      origin=$(jq -r .origin "$state")
      # A branch of another repository has no origin here: its last commit is
      # made up, and it is no commit ahead.
      linked=$(jq -r --argjson n "$n" --arg repo "$repo" '.issues[] | select(.number == $n) | (.linked // [])[]
        | if type == "string" then "\($repo)\t\(.)" else "\(.repo)\t\(.name)" end' "$state" |
        while IFS=$'\t' read -r r b; do
          oid=0000000000000000000000000000000000000000 ahead=0
          [ "$r" != "$repo" ] || { oid=$(git -C "$origin" rev-parse "refs/heads/$b") ahead=$(git -C "$origin" rev-list --count "main..refs/heads/$b"); }
          jq -nc --arg b "$b" --arg oid "$oid" --argjson ahead "$ahead" --arg r "$r" '{ref: {name: $b,
            repository: {nameWithOwner: $r}, target: {oid: $oid, committedDate: "2026-11-03T00:00:00Z"}, compare: {behindBy: $ahead}}}'
        done | jq -sc .)
      closing=$(jq -c --argjson n "$n" '(.prs // [])[] | select(any(.closes[]; . == $n))' "$state" |
        while read -r p; do
          oid=$(git -C "$origin" rev-parse "refs/heads/$(jq -r .headRefName <<<"$p")")
          jq -c --arg oid "$oid" --arg repo "$repo" '{number, state, author, headRefName, headRefOid: $oid,
            headRepository: {nameWithOwner: $repo}}' <<<"$p"
        done | jq -sc .)
      out "$(jq -c --argjson n "$n" --argjson linked "$linked" --argjson closing "$closing" '. as $s
        | ($s.issues[] | select(.number == $n and (.repo // $s.repo) == $s.repo)) as $i
        | {data: {viewer: {login: $s.me}, repository: {nameWithOwner: $s.repo, defaultBranchRef: {name: "main"},
          issue: {state: $i.state, assignees: {nodes: [$i.assignees[] | {login: .}]},
            labels: {nodes: [$i.labels[] | {name: .}]}, linkedBranches: {nodes: $linked},
            closedByPullRequestsReferences: {nodes: $closing}}}}}' "$state")"
    elif [[ $* == *'search(query: '* ]]; then # the searches of collect.sh: the issues whose title or body holds the words, and every pull request
      qs=$(for a in "${args[@]}"; do [[ $a != q[0-9]*_*=* ]] || printf '%s\n' "$a"; done)
      out "$(jq -Rsc --slurpfile s "$state" <<<"$qs" '$s[0] as $s
        | reduce (split("\n")[] | select(length > 0) | capture("^q(?<k>[0-9]+_(?<t>issue|pr))=repo:(?<r>[^ ]+) is:(issue|pr) (?<q>.*)$")) as $a ({};
          .["s\($a.k)"] = (if $a.t == "issue" then [$s.issues[] | select((.repo // $s.repo) == $a.r and (.number | IN(($s.unreadable // [])[]) | not)
              and ((.title + " " + .body) | ascii_downcase | contains($a.q | ascii_downcase)))
            | {__typename: "Issue", number, title, state, stateReason: (.stateReason // null), labels: {nodes: [.labels[] | {name: .}]}}]
            else [($s.prs // [])[] | {__typename: "PullRequest", number, title, state}] end
            | {issueCount: length, pageInfo: {hasNextPage: false, endCursor: null}, nodes: .}))
        | {data: .}')"
    elif [[ $* == *issueOrPullRequest* ]]; then # the entries of collect.sh, with no timeline, of issues only
      nums=$(grep -oE 'n[0-9]+: issueOrPullRequest' <<<"$*" | grep -oE '^n[0-9]+' | tr -d n | jq -sc .)
      out "$(jq -c --argjson nums "$nums" '. as $s | {data: {viewer: {login: .me}, repository: (reduce
        (.issues[] | select((.number | IN($nums[])) and (.repo // $s.repo) == $s.repo and (.number | IN(($s.unreadable // [])[]) | not)))
        as $i ({}; .["n\($i.number)"] = {__typename: "Issue",
          number: $i.number, title: $i.title, state: $i.state, stateReason: ($i.stateReason // null), body: $i.body,
          repository: {nameWithOwner: $s.repo}, labels: {nodes: [$i.labels[] | {name: .}]},
          assignees: {nodes: [$i.assignees[] | {login: .}]}, linkedBranches: {nodes: [($i.linked // [])[] | {ref: {name: (if type == "string" then . else .name end)}}]},
          closedByPullRequestsReferences: {nodes: [($s.prs // [])[] | select(any(.closes[]; . == $i.number))
            | {number, state, author}]}, timelineItems: {totalCount: 0, nodes: []},
          comments: {totalCount: ($i.comments | length), nodes: [$i.comments[] | {author: {login: .author}, body}]},
          duplicateOf: (if $i.duplicateOf then {number: $i.duplicateOf, repository: {nameWithOwner: $s.repo}} else null end)}))}}' "$state")"
    elif [[ $* == *closingIssuesReferences\(* ]]; then # closes.sh
      out "$(jq -c --argjson n "$(sed -n 's/^pr=//p' <<<"$(printf '%s\n' "${args[@]}")")" '. as $s | {data: {repository: {nameWithOwner: .repo,
        pullRequest: (.prs[] | select(.number == $n) | {id: "PR_\(.number)", body: (.body // ""),
          closingIssuesReferences: {nodes: [(.closes // [])[] | {id: "I_\(.)", number: ., repository: {nameWithOwner: $s.repo}}]}})}}}' "$state")"
    elif [[ $* == *removeCloseIssueReferences\(* ]]; then # a link that is removed stays away after an edit of the body
      save --argjson n "$(sed -n 's/^pr=PR_//p' <<<"$(printf '%s\n' "${args[@]}")")" --argjson i "$(sed -n 's/^issue=I_//p' <<<"$(printf '%s\n' "${args[@]}")")" \
        '(.prs[] | select(.number == $n)) |= (.closes -= [$i] | .removed = ((.removed // []) + [$i]))'
    else
      echo "fake gh: no answer for: $*" >&2
      exit 1
    fi
    ;;
  'issue view')
    if jq -e --argjson n "$num" 'any((.unreadable // [])[]; . == $n)' "$state" >/dev/null &&
      { [ -z "$fields" ] || [[ ,$fields, == *,title,* || ,$fields, == *,body,* ]]; }; then
      echo 'HTTP 502: Bad Gateway (https://api.github.com/graphql)' >&2
      exit 1
    fi
    if [ -n "$fields" ]; then
      out "$(issues | jq -c --argjson n "$num" '.[] | select(.number == $n)' | pick .)"
    else
      issues | jq -r --argjson n "$num" '.[] | select(.number == $n)
        | "title:\t\(.title)\nstate:\t\(.state)\nassignees:\t\([.assignees[].login] | join(", "))\nlabels:\t\([.labels[].name] | join(", "))\nmilestone:\t\(.milestone.title // "")\n--\n\(.body)\n",
          (.comments[] | "-- \(.author.login)\n\(.body)\n")'
    fi
    ;;
  'issue list')
    out "$(issues | jq -c --arg s "$list_state" --arg q "$search" --argjson u "$(jq -c '.unreadable // []' "$state")" '[.[]
      | select(.number | IN($u[]) | not) | select($s == "all" or (.state | ascii_downcase) == $s)
      | select($q == "" or ((.title + " " + .body) | ascii_downcase | contains($q | ascii_downcase)))]' | pick '.[]' | jq -sc .)"
    ;;
  'issue create')
    l=$(labels --label -l) missing=$(unknown "$l")
    [ -z "$missing" ] || { echo "could not add label: '$missing' not found" >&2; exit 1; }
    num=$(jq '[.issues[].number, (.prs // [])[].number] | max + 1' "$state")
    save --argjson n "$num" --arg t "$(value --title -t)" --arg b "$(text)" --arg m "$(value --milestone -m)" \
      --argjson l "$l" --arg me "$me" --arg a "$(value --assignee -a)" \
      '.issues += [{number: $n, title: $t, body: $b, state: "OPEN", labels: $l, comments: [],
        assignees: (if $a == "" then [] elif $a == "@me" then [$me] else [$a] end),
        milestone: (if $m == "" then null else $m end)}]'
    logged create "$num"
    echo "https://github.com/$repo/issues/$num"
    ;;
  'issue edit')
    t=$(value --title -t) b=$(text) who=$(value --add-assignee) add=$(labels --add-label) remove=$(labels --remove-label)
    # As gh, a label that the repository lacks stops the edit before any write.
    missing=$(unknown "$(jq -nc --argjson a "$add" --argjson r "$remove" '$a + $r')")
    [ -z "$missing" ] || { echo "failed to update https://github.com/$repo/issues/$num: '$missing' not found" >&2; exit 1; }
    [ "$who" != @me ] || who=$me
    [ -z "$t" ] || save --argjson n "$num" --arg t "$t" '(.issues[] | select(.number == $n) | .title) = $t'
    [ -z "$b" ] || save --argjson n "$num" --arg b "$b" '(.issues[] | select(.number == $n) | .body) = $b'
    [ -z "$who" ] || save --argjson n "$num" --arg who "$who" '(.issues[] | select(.number == $n) | .assignees) |= (. + [$who] | unique)'
    save --argjson n "$num" --argjson a "$add" --argjson r "$remove" '(.issues[] | select(.number == $n) | .labels)
      |= (. + $a | unique | map(select(ascii_downcase as $x | all($r[]; ascii_downcase != $x))))'
    logged edit "$num${b:+ body}"
    echo "https://github.com/$repo/issues/$num"
    ;;
  'issue comment')
    comment "$num" "$(text)"
    echo "https://github.com/$repo/issues/$num#issuecomment-1"
    ;;
  'issue close')
    dup=$(value --duplicate-of) reason=$(value --reason -r) c=$(value --comment -c)
    dup=${dup##*/} dup=${dup#\#}
    [ -z "$c" ] || comment "$num" "$c"
    save --argjson n "$num" --arg dup "$dup" --arg r "$reason" '(.issues[] | select(.number == $n)) |= (.state = "CLOSED"
      | .stateReason = (if $dup != "" or $r == "duplicate" then "DUPLICATE" elif $r == "not planned" then "NOT_PLANNED" else "COMPLETED" end)
      | .duplicateOf = (if $dup == "" then null else ($dup | tonumber) end))'
    logged close "$num"
    echo "✓ Closed issue $repo#$num"
    ;;
  'issue develop')
    if [[ $* == *--list* ]]; then
      jq -r --argjson n "$num" --arg repo "$repo" '.issues[] | select(.number == $n) | (.linked // [])[]
        | if type == "string" then {name: ., repo: $repo} else . end | "\(.name)\thttps://github.com/\(.repo)/tree/\(.name)"' "$state"
    else
      # A branch that the origin has already stays as it is, and is linked once.
      b=$(value --name) origin=$(jq -r .origin "$state")
      git -C "$origin" show-ref -q --verify "refs/heads/$b" || git -C "$origin" branch "$b" main
      save --argjson n "$num" --arg b "$b" '(.issues[] | select(.number == $n) | .linked) |= ((. // []) | if any(.[]; . == $b) then . else . + [$b] end)'
      logged develop "$num"
      echo "github.com/$repo/tree/$b"
      tree=$(value --worktree)
      if [ -n "$tree" ]; then git fetch -q origin "$b" && git worktree add -q -b "$b" "$tree" "origin/$b"
      elif [[ $* == *--checkout* ]]; then git fetch -q origin "$b" && git checkout -q -b "$b" "origin/$b"; fi
    fi
    ;;
  'pr list')
    out "$(jq -c --arg h "$(value --head -H)" --arg base "$(value --base -B)" --arg s "$list_state" '(.prs // [])[]
      | select(($h == "" or .headRefName == $h) and ($base == "" or $base == "main")) | . + {baseRefName: "main"}
      | select($s == "all" or (.state | ascii_downcase) == $s)' "$state" | pick . | jq -sc .)"
    ;;
  'pr view') # with --json only, by number, by branch, or of the current branch
    b=${args[2]:-}
    [[ $b != -* ]] || b=$(git branch --show-current 2>/dev/null)
    pr=$(jq -c --arg n "$num" --arg b "$b" --arg repo "$repo" '(.prs // [])[]
      | select(if $n == "" then .headRefName == $b else .number == ($n | tonumber) end)
      | {isCrossRepository: false} + . + {baseRefName: "main", url: "https://github.com/\($repo)/pull/\(.number)",
             closingIssuesReferences: [(.closes // [])[] | {number: ., url: "https://github.com/\($repo)/issues/\(.)"}]}' "$state")
    [ -n "$pr" ] || [ -n "$num" ] || { echo "no pull requests found for branch \"$b\"" >&2; exit 1; }
    [ -n "$pr" ] || { echo "GraphQL: Could not resolve to a PullRequest with the number of $num. (repository.pullRequest)" >&2; exit 1; }
    out "$(pick . <<<"$pr")"
    ;;
  'pr create') # from --head or the current branch, which the origin must hold; closes comes from its keywords and its linked issues
    b=$(value --head -H) t=$(value --title -t) body=$(text) who=$(value --assignee -a)
    [ "$who" != @me ] || who=$me
    b=${b:-$(git branch --show-current 2>/dev/null)}
    [ -n "$(git -C "$(jq -r .origin "$state")" rev-list -n 1 "main..refs/heads/$b" 2>/dev/null)" ] ||
      { echo "pull request create failed: GraphQL: Head sha can't be blank, No commits between main and $b (createPullRequest)" >&2; exit 1; }
    ! jq -e --arg b "$b" 'any((.prs // [])[]; .headRefName == $b and .state == "OPEN")' "$state" >/dev/null ||
      { echo "a pull request for branch \"$b\" into branch \"main\" already exists" >&2; exit 1; }
    num=$(jq '[.issues[].number, (.prs // [])[].number] | max + 1' "$state")
    save --argjson n "$num" --arg t "$t" --arg b "$b" --arg body "$body" --arg me "$me" --arg who "$who" '
      ([.issues[] | select(any((.linked // [])[]; . == $b)) | .number]) as $linked
      | .prs = (.prs // []) + [{number: $n, title: $t, state: "OPEN", author: {login: $me}, headRefName: $b, body: $body,
        assignees: (if $who == "" then [] else [{login: $who}] end),
        closes: ($linked + [$body | scan("(?i)\\b(?:close[sd]?|fix(?:e[sd])?|resolve[sd]?):?\\s+#([0-9]+)") | .[0] | tonumber] | unique)}]'
    echo "https://github.com/$repo/pull/$num"
    ;;
  'pr checks') echo "no checks reported on the '$(git branch --show-current 2>/dev/null)' branch" >&2; exit 1 ;;
  'pr edit') # by number or of the current branch; a body, an assignee, and other flags with no effect
    who=$(value --add-assignee)
    [ "$who" != @me ] || who=$me
    [ -n "$num" ] || num=$(jq -r --arg b "$(git branch --show-current 2>/dev/null)" '(.prs // [])[] | select(.headRefName == $b) | .number' "$state")
    jq -e --argjson n "${num:-0}" 'any((.prs // [])[]; .number == $n)' "$state" >/dev/null ||
      { echo "GraphQL: Could not resolve to a PullRequest with the number of $num. (repository.pullRequest)" >&2; exit 1; }
    if [ -n "$(value --body-file -F --body -b)" ]; then
      h=$(jq -r --argjson n "$num" '.prs[] | select(.number == $n) | .headRefName' "$state")
      save --argjson n "$num" --arg h "$h" --arg b "$(text)" '([.issues[] | select(any((.linked // [])[]; . == $h)) | .number]) as $linked
        | (.prs[] | select(.number == $n)) |= (.body = $b
        | .closes = ($linked - (.removed // []) + [$b | scan("(?i)\\b(?:close[sd]?|fix(?:e[sd])?|resolve[sd]?):?\\s+#([0-9]+)") | .[0] | tonumber] | unique))'
    fi
    [ -z "$who" ] || save --argjson n "$num" --arg who "$who" '(.prs[] | select(.number == $n)) |= (.assignees = ((.assignees // []) + [{login: $who}] | unique))'
    echo "https://github.com/$repo/pull/$num"
    ;;
  'repo view') out "$(jq -c '{nameWithOwner: .repo, visibility, defaultBranchRef: {name: "main"}, description: (.description // ""),
      repositoryTopics: ((.topics // []) | if . == [] then null else map({name: .}) end), licenseInfo: null}' "$state")" ;;
  'repo edit')
    d=$(value --description -d)
    [ -z "$d" ] || save --arg d "$d" '.description = $d'
    save --argjson a "$(labels --add-topic)" --argjson r "$(labels --remove-topic)" '.topics = ((.topics // []) + $a | unique) - $r'
    echo "✓ Edited repository $repo"
    ;;
  'label list') out "$(jq -c '[(.labels // [])[] | {name: .}]' "$state")" ;; # all of them: a search on GitHub matches more than the name
  'label create')
    [[ $* == *--force* ]] || ! jq -e --arg l "${args[2]}" 'any((.labels // [])[]; ascii_downcase == ($l | ascii_downcase))' "$state" >/dev/null ||
      { echo "label with name \"${args[2]}\" already exists; use \`--force\` to update its color and description" >&2; exit 1; }
    save --arg l "${args[2]}" '.labels |= (. // [] | if any(.[]; ascii_downcase == ($l | ascii_downcase)) then . else . + [$l] end)'
    echo "✓ Label \"${args[2]}\" created in $repo" ;;
  'auth status') echo "github.com: Logged in to github.com account $me" ;;
  *) echo "fake gh: no answer for: $*" >&2; exit 1 ;;
esac
