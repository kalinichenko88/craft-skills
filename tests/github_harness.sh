#!/usr/bin/env bash
# The setup and the helpers that the tests of the github module source: `git
# grep` of its name gives them. Its name does not end in _test.sh, so make test
# does not run it alone.
#
# It sets root, scripts, fixtures and tmp, removes tmp at exit, and puts a
# fake gh first on PATH. The fake answers from payloads recorded on this
# repository, filtered through jq as gh's own --jq does, and logs every call,
# so no test reaches GitHub. A fake sleep makes each wait short. It defines
# fail, check, answer, writes and stops.

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
scripts=$root/skills/github/scripts
fixtures=$root/tests/fixtures/github
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

mkdir "$tmp/bin"
cat >"$tmp/bin/gh" <<'EOF'
#!/usr/bin/env bash
echo "$*" >>"$FAKE/calls"
case "$*" in *"${FAKE_FAIL:-no failure asked}"*) echo 'gh: HTTP 502' >&2; exit 1 ;; esac
filter=.
for ((i = 1; i <= $#; i++)); do
  j=$((i + 1))
  case ${!i} in --jq) filter=${!j} ;; --silent) exec >/dev/null ;; esac
done
# json <file>: the file in $FAKE, else in $FIXTURES, else [].
json() { cat "$FAKE/$1" 2>/dev/null || cat "$FIXTURES/$1" 2>/dev/null || echo '[]'; }
# A search answers its variable q<i>_issue from issues-<name>.json and
# q<i>_pr from prs-<name>.json, in pages of $FAKE_PAGE hits; the cursor is
# the offset of the next page. $FAKE_HITS, when set, is the count of hits
# that GitHub gives. As GitHub's search, which does not follow a rename, a
# search finds nothing without the resolved repository.
searches() {
  local v k t name after f
  for v in "$@"; do
    case $v in q[0-9]*_*=*) ;; *) continue ;; esac
    k=${v%%=*} name=${v#*=}
    t=${k#*_} f=prs
    [ "$t" != issue ] || f=issues
    case $name in "repo:kalinichenko88/agent-skills is:$t "*) name=${name#* is:"$t" } ;; *) name=none ;; esac
    after=$(grep -oE "s${k#q}: search\(query: \\\$$k, type: ISSUE, first: 100, after: \"[0-9]+\"" <<<"$*" | grep -oE '[0-9]+"$' | tr -d '"')
    json "$f-$name.json" | jq --arg s "s${k#q}" --arg t "$t" --argjson k "${after:-0}" --argjson p "${FAKE_PAGE:-100}" --arg hits "${FAKE_HITS:-}" '
      [.[] | if $t == "issue" then {__typename: "Issue", number, title, state, stateReason, labels: {nodes: .labels}}
        else {__typename: "PullRequest", number, title, state} end] as $all
      | {($s): {issueCount: (if $hits == "" then ($all | length) else ($hits | tonumber) end),
          pageInfo: {hasNextPage: ($all | length > $k + $p), endCursor: ($k + $p | tostring)}, nodes: $all[$k:$k + $p]}}'
  done | jq -s '{data: add}'
}
case "$1 $2" in
  'api repos/{owner}/{repo}') echo kalinichenko88/agent-skills ;;
  'api user') echo kalinichenko88 ;;
  'api graphql')
    case "$*" in *'search(query: '*) searches "$@" | jq -r "$filter"; exit ;; esac
    # A branch of $FAKE/origin.git, with $FAKE/rules over its rules, and its
    # deletion, which GitHub refuses at another commit.
    for v in "$@"; do case $v in ref=* | at=*) printf -v "${v%%=*}" %s "${v#*=}" ;; esac; done
    case "$*" in
      *'ref(qualifiedName: $ref)'*)
        o=$(git -C "$FAKE/origin.git" rev-parse -q --verify "$ref") || o=''
        json rules | jq --arg o "$o" --arg n "${ref#refs/heads/}" --arg d "$(cat "$FAKE/default" 2>/dev/null || echo main)" '
          {data: {repository: {id: "R_1", defaultBranchRef: {name: $d}, ref: (if $o == "" then null else
            {name: $n, target: {oid: $o}, refUpdateRule: null, rules: {nodes: [{type: "REQUIRED_STATUS_CHECKS"}]}} + (add // {}) end)}}}' | jq -r "$filter"
        exit ;;
      *'updateRefs(input: '*)
        [ ! -f "$FAKE/moved" ] || git -C "$FAKE/origin.git" update-ref "$ref" main
        case "$*" in *'beforeOid: $at,'*) ;; *) at='' ;; esac
        git -C "$FAKE/origin.git" update-ref -d "$ref" ${at:+"$at"} 2>/dev/null || { echo 'gh: Something went wrong while executing your query' >&2; exit 1; }
        exit ;;
    esac
    # As GitHub, only the issues that the query asks for.
    asked=$(grep -oE 'n[0-9]+: issueOrPullRequest' <<<"$*" | cut -d: -f1 | jq -Rsc 'split("\n") - [""]')
    jq --argjson asked "$asked" 'if $asked == [] then . else
      .data.repository |= with_entries(select(.key as $k | any($asked[]; . == $k))) end' \
      "$FAKE/graphql.json" | jq -r "$filter"
    # graphql.next.json, when there, answers from the next call on.
    [ ! -f "$FAKE/graphql.next.json" ] || mv "$FAKE/graphql.next.json" "$FAKE/graphql.json" ;;
  'issue list') json open-issues.json | jq -r "$filter" ;; # the open issues: collect.sh lists them with no search
  'pr view') jq -r "$filter" "$FAKE/pr.json" ;;
  'pr edit') ;;
  'pr list') case "$* " in *'--base fix/91-rows --state open '*) cat "$FAKE/on-top" 2>/dev/null || true ;; *) echo 99 ;; esac ;;
  # Each list of the checks takes the next of checks.1, checks.2 and so on; the
  # last one stays. An empty file is a pull request with no check, and one with
  # the word error a read that failed.
  'pr checks')
    f=$(ls "$FAKE"/checks.[0-9] | head -n 1)
    [ -s "$f" ] || { echo "no checks reported on the 'fix/91-rows' branch" >&2; rc=1; }
    ! grep -qx error "$f" || { echo 'gh: HTTP 502' >&2; rc=1; }
    [ "${rc:-0}" = 1 ] || { echo 'A new release of gh is available' >&2; jq -r "$filter" "$f"; }
    [ "$(ls "$FAKE"/checks.[0-9] | wc -l)" -eq 1 ] || rm "$f"
    exit "${rc:-0}" ;;
  # As gh, a refused merge fails and leaves the pull request open.
  'pr merge')
    [ ! -f "$FAKE/refused" ] || { cat "$FAKE/refused" >&2; exit 1; }
    case $* in *--auto*) [[ $(jq -r .mergeStateStatus "$FAKE/pr.json") =~ ^(CLEAN|HAS_HOOKS|UNSTABLE)$ ]] || exit 0 ;; esac
    [ ! -f "$FAKE/lost" ] || exec rm "$FAKE/pr.json" # merged, and no later read of it has an answer
    jq '.state = "MERGED"' "$FAKE/pr.json" >"$FAKE/pr.new" && mv "$FAKE/pr.new" "$FAKE/pr.json" ;;
  'issue view')
    jq ".data.repository.n$3 | {body, assignees: [.assignees.nodes[]?]}" "$FAKE/graphql.json" | jq -r "$filter" ;;
  'issue edit') while [ $# -gt 0 ] && [ "$1" != --body-file ]; do shift; done; [ $# = 0 ] || cp "$2" "$FAKE/body" ;;
  'label list') if [ -f "$FAKE/labels.json" ]; then jq -r "$filter" "$FAKE/labels.json"; fi ;;
  'issue comment') ;;
  'issue develop')
    [ "$3" != --list ] || cat "$FAKE/linked" 2>/dev/null || true ;;
  'repo view') echo '{"defaultBranchRef":{"name":"trunk"}}' | jq -r "$filter" ;;
  *) echo "fake gh: no answer for: $*" >&2; exit 1 ;;
esac
EOF
# The scripts wait for GitHub: here a wait is short, and the log counts it.
cat >"$tmp/bin/sleep" <<'EOF'
#!/bin/sh
echo "sleep $1" >>"$FAKE/calls"
exec /bin/sleep 0.02
EOF
chmod +x "$tmp/bin/gh" "$tmp/bin/sleep"
export PATH="$tmp/bin:$PATH" FAKE="$tmp" FIXTURES="$fixtures" TMPDIR="$tmp"

fail() {
  printf 'FAIL: %s\n' "$1"
  [ -z "${2:-}" ] || printf '%s\n' "$2"
  exit 1
}
check() { [ "$2" = "$3" ] || fail "$1" "$(printf 'want: %s\ngot:  %s' "$2" "$3")"; }
# Sets the GraphQL answer: issues and PRs #4 to #10 as recorded, with #5, or
# the path $2, changed by the jq filter $1.
answer() { jq "${2:-.data.repository.n5} |= ($1)" "$fixtures/${3:-tracker.json}" >"$tmp/graphql.json"; }
writes() { grep -E '^issue (edit|comment)|^issue develop [0-9]+ --name|^pr (edit|merge)' "$tmp/calls" || true; }

# bash 3.2 runs an EXIT trap with $? at 0 when set -u stops a script. stops
# <script> <n> <args> copies the scripts, puts a stop after the n-th line that
# sets an EXIT trap in that script, and runs the copy with a finished from the
# environment. Two stops: an unbound variable, the case itself, and an exit 0,
# which gives the trap the $? of 0 of bash 3.2 on any bash. Each must exit
# non-zero, show that it reached the stop, and leave nothing in TMPDIR.
stops() {
  local script=$1 at=$2 stop mark before out
  shift 2
  for stop in unbound exit; do
    rm -rf "$tmp/stopped"
    cp -R "$scripts" "$tmp/stopped"
    awk -v at="$at" -v stop="$stop" '{ print } !/^[ \t]*#/ && /trap .* EXIT/ && ++n == at {
      print (stop == "exit" ? "echo stop-after-trap; exit 0" : ": \"$unbound_after_trap\"") }' \
      "$scripts/$script" >"$tmp/stopped/$script"
    mark='stop-after-trap'
    [ "$stop" = exit ] || mark='unbound_after_trap: unbound variable'
    before=$(ls -A "$tmp")
    out=$(finished=1 bash "$tmp/stopped/$script" "$@" 2>&1) && fail "$script $at exits 0 after its $stop stop" "$out"
    case $out in *"$mark"*) ;; *) fail "$script $at stops before its $stop stop" "$out" ;; esac
    check "$script $at leaves nothing in TMPDIR after its $stop stop" "$before" "$(ls -A "$tmp")"
  done
}
