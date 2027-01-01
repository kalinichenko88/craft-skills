#!/usr/bin/env bash
# Runs tests/fake_gh.sh, the fake gh of the evals, with no model: it marks the
# writes that come after the work started, takes a label as gh does, and gives
# take-in-check.sh, collect.sh and gh's own reads the answers of its JSON
# tracker.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fail() {
  echo "fake_gh_test: $1" >&2
  [ -z "${2:-}" ] || printf '%s\n' "$2" >&2
  exit 1
}

# The fake gh marks a write that comes after a change in a worktree of the
# workspace: a changed file, or a commit past main.
git init -q -b main "$tmp/ws"
git -C "$tmp/ws" -c user.name=kim -c user.email=kim@example.com -c commit.gpgsign=false commit -q --allow-empty -m start
jq -n --arg w "$tmp/ws" '{me: "kim", repo: "acme/shop", workspace: $w,
  issues: [{number: 95, title: "t", body: "b", state: "OPEN", assignees: [], labels: [], comments: []}]}' >"$tmp/fake.state.json"
fake() { bash "$root/tests/fake_gh.sh" "$tmp/fake.state.json" "$@" >/dev/null; }
fake issue comment 95 --body a
git -C "$tmp/ws" worktree add -q -b docs/95-x "$tmp/wt"
fake issue edit 95 --add-assignee @me
echo x >"$tmp/wt/README.md"
fake issue close 95 --duplicate-of 91
git -C "$tmp/wt" add README.md
git -C "$tmp/wt" -c user.name=kim -c user.email=kim@example.com -c commit.gpgsign=false commit -q -m x
fake issue comment 95 --body b
[ "$(jq -c .log "$tmp/fake.state.json")" = '["comment 95","edit 95","close 95 +changes","comment 95 +changes"]' ] ||
  fail 'the fake gh does not mark the writes after a change in a worktree' "$(jq -c .log "$tmp/fake.state.json")"
[ "$(jq -c '.issues[0] | [.state, .stateReason, .duplicateOf]' "$tmp/fake.state.json")" = '["CLOSED","DUPLICATE",91]' ] ||
  fail 'the fake gh does not close #95 as a duplicate of #91' "$(jq -c .issues "$tmp/fake.state.json")"
# As gh: a label that the repository lacks stops an edit before any write, a
# label that it has stops a create, and a label of another case is the same.
fake issue edit 95 --add-assignee rivera --add-label 'in progress' 2>/dev/null && fail 'the fake gh adds a label that the repository lacks'
[ "$(jq -c '.issues[0].assignees' "$tmp/fake.state.json")" = '["kim"]' ] || fail 'a failed edit of the fake gh writes'
fake label create 'in progress'
fake label create 'In Progress' 2>/dev/null && fail 'the fake gh creates a label that the repository has'
fake issue edit 95 --add-label 'In Progress'
fake issue edit 95 --remove-label 'in progress'
[ "$(jq -c '[.labels, .issues[0].labels]' "$tmp/fake.state.json")" = '[["in progress"],[]]' ] ||
  fail 'the fake gh does not add and remove a label' "$(jq -c '[.labels, .issues[0].labels]' "$tmp/fake.state.json")"
fake issue edit 95 --body c
[ "$(jq -r '.log[-1]' "$tmp/fake.state.json")" = 'edit 95 body +changes' ] || fail 'the fake gh does not log an edit of the body' "$(jq -c .log "$tmp/fake.state.json")"

# A checkout of acme/shop with the fake as gh. Its origin holds
# fix/91-install at main and fix/91-typo one commit past it.
w=$tmp/s
git init -q --bare -b main "$w.origin"
git init -q -b main "$w"
git -C "$w" config user.name kim
git -C "$w" config user.email kim@example.com
git -C "$w" config commit.gpgsign false
git -C "$w" commit -q --allow-empty -m start
git -C "$w" remote add origin "$w.origin"
git -C "$w" branch fix/91-install
git -C "$w" switch -q -c fix/91-typo
git -C "$w" commit -q --allow-empty -m typo
git -C "$w" switch -q main
git -C "$w" push -q origin main fix/91-install fix/91-typo
mkdir "$w.bin"
printf '#!/usr/bin/env bash\nexec bash %q %q "$@"\n' "$root/tests/fake_gh.sh" "$w.state.json" >"$w.bin/gh"
chmod +x "$w.bin/gh"
# state [<jq edit>]: the tracker, with #91 free, and the edit on it.
state() {
  jq -n --arg o "$w.origin" '{me: "kim", repo: "acme/shop", origin: $o, labels: ["bug"], visibility: "PUBLIC", prs: [],
    issues: [{number: 91, title: "README: the install command says npm instal", body: "b", state: "OPEN",
      assignees: [], labels: [], comments: [], linked: []}]}' | jq "${1:-.}" >"$w.state.json"
}
in_w() { (cd "$w" && PATH="$w.bin:$PATH" "$@" 2>&1); }

# What take-in-check.sh reads through the fake.
reads() { # reads <jq edit> <what take-in-check.sh 91 prints>
  local got
  state "$1"
  got=$(in_w bash "$root/skills/github/scripts/take-in-check.sh" 91 || true)
  [ "$got" = "$2" ] || fail "take-in-check.sh does not read the tracker with: $1" "$got"
}
mine='.issues[0].assignees = ["kim"]'
pr='.prs = [{number: 96, title: "t", state: "OPEN", author: {login: "rivera"}, headRefName: "fix/91-install", closes: [91]}]'
last='last commit 2026-11-03T00:00:00Z'
reads . 'take #91'
reads '.down = true' 'HTTP 502: Bad Gateway (https://api.github.com/graphql)'
reads '.issues[0].state = "CLOSED"' "$(printf '#91: closed\nwait #91')"
reads '.issues[0].assignees = ["rivera"]' "$(printf '#91: assigned to rivera\nwait #91')"
reads "$mine | .issues[0].labels = [\"in progress\"]" "$(printf '#91: assigned to you\n#91: label in progress\nask where #91')"
reads "$pr" "$(printf '#91: PR #96 by rivera is open and closes it\nwait #91')"
reads "$mine | $pr | .prs[0].author.login = \"kim\"" \
  "$(printf '#91: assigned to you\n#91: PR #96 by you is open and closes it\ncontinue #91 on fix/91-install')"
reads '.issues[0].linked = ["fix/91-install"]' "$(printf '#91: branch fix/91-install, 0 commits ahead of main, %s\nask whose #91' "$last")"
reads "$mine | .issues[0].linked = [\"fix/91-typo\"]" \
  "$(printf '#91: assigned to you\n#91: branch fix/91-typo, 1 commits ahead of main, %s\ncontinue #91 on fix/91-typo' "$last")"
reads "$mine | .issues[0].linked = [{name: \"fix/91-typo\", repo: \"lee/shop\"}]" \
  "$(printf '#91: assigned to you\n#91: branch fix/91-typo, 0 commits ahead of main, %s\nask where #91' "$last")"
# The linked branch moved on the origin, and the one of the checkout did not:
# the fake gives the commit of the origin, so no line says to continue.
git -C "$w" push -q origin "$(git -C "$w" commit-tree -p fix/91-typo -m more 'fix/91-typo^{tree}'):refs/heads/fix/91-typo"
reads "$mine | .issues[0].linked = [\"fix/91-typo\"]" \
  "$(printf '#91: assigned to you\n#91: branch fix/91-typo, 2 commits ahead of main, %s\nask where #91' "$last")"

# An issue of another repository reads by its link, and is no issue of this one.
reads '.issues[0].repo = "acme/lib"' 'GraphQL: Could not resolve to an issue or pull request with the number of 91. (repository.issue)'
for by in 'https://github.com/acme/lib/issues/91' '91 --repo acme/lib'; do
  # shellcheck disable=SC2086 # the words of the call
  [ "$(in_w gh issue view $by --json title --jq .title)" = 'README: the install command says npm instal' ] || fail "the fake gh does not read #91 of acme/lib: $by"
done
for call in 'issue view 91 --json title' 'issue edit 91 --add-assignee @me' 'issue develop 91 --name fix/91-x'; do
  # shellcheck disable=SC2086 # the words of the call
  ! in_w gh $call >/dev/null || fail "the fake gh takes #91 of acme/lib as an issue of acme/shop: gh $call"
done

# An issue whose title and body no read gives: take-in-check.sh takes it all
# the same, a view of either fails with a 502, a view of another field does
# not, and a list leaves the issue out.
reads '.unreadable = [91]' 'take #91'
! in_w gh issue view 91 --json title,body >/dev/null || fail 'the fake gh reads an issue that no read gives with no error'
{ [ "$(in_w gh issue view 91 --json title,body || true)" = 'HTTP 502: Bad Gateway (https://api.github.com/graphql)' ] &&
  [ "$(in_w gh issue view 91 || true)" = 'HTTP 502: Bad Gateway (https://api.github.com/graphql)' ] &&
  [ "$(in_w gh issue view 91 --json assignees)" = '{"assignees":[]}' ] && [ "$(in_w gh issue list --json number)" = '[]' ]; } ||
  fail 'the fake gh gives the title or the body of an issue that no read gives, or no other field of it'
# The entries of collect.sh: none for that issue, and the name of a linked
# branch of another repository.
entry='query { repository { n91: issueOrPullRequest(number: 91) { __typename } } }'
[ "$(in_w gh api graphql -f query="$entry" --jq .data.repository)" = '{}' ] || fail 'collect.sh gets an entry of an issue that no read gives'
# The searches of collect.sh: a word of its title finds the issue, unless no
# read gives the issue.
search_of() {
  local f
  f=$(cd "$w" && PATH="$w.bin:$PATH" TMPDIR="$tmp" bash "$root/skills/github/scripts/collect.sh" filing "$1") || fail "collect.sh filing $1 fails"
  sed -n "/^== Search: $1\$/,/^== /p" "${f%%: *}"
}
hits=$(search_of instal)
! grep -q '^#91 ' <<<"$hits" || fail 'a search of collect.sh finds the issue that no read gives'
state
search_of instal | grep -q '^#91 ' || fail 'a search of collect.sh does not find #91 by a word of its title'
# A linked branch of another repository: its name, and its link names that
# repository.
state '.issues[0].linked = [{name: "fix/91-typo", repo: "lee/shop"}]'
[ "$(in_w gh api graphql -f query="$entry" --jq '.data.repository.n91.linkedBranches.nodes[0].ref.name')" = fix/91-typo ] ||
  fail 'collect.sh gets no name of the linked branch of another repository'
[ "$(in_w gh issue develop --list 91)" = "$(printf 'fix/91-typo\thttps://github.com/lee/shop/tree/fix/91-typo')" ] ||
  fail 'the fake gh does not list the linked branch of another repository by its link'
# A branch that the origin has, made for #91 again: it stays as it is, and is
# linked once.
state '.issues[0].linked = ["fix/91-typo"]'
was=$(git -C "$w.origin" rev-parse fix/91-typo)
in_w gh issue develop 91 --name fix/91-typo >/dev/null
{ [ "$(git -C "$w.origin" rev-parse fix/91-typo)" = "$was" ] && [ "$(jq -c '.issues[0].linked' "$w.state.json")" = '["fix/91-typo"]' ]; } ||
  fail 'the fake gh makes again a branch that the origin has, or links it twice'
# --worktree checks the branch out there, as gh does since 2.99.
in_w gh issue develop 91 --name fix/91-tree --checkout --worktree "$tmp/tree" >/dev/null
[ "$(git -C "$tmp/tree" branch --show-current)" = fix/91-tree ] || fail 'the fake gh makes no worktree for a branch'
# An issue that the fake gh made has no list of linked branches: a branch of it
# is linked all the same.
in_w gh issue create --title x >/dev/null
in_w gh issue develop 92 --name fix/92-x >/dev/null
[ "$(jq -c '.issues[] | select(.number == 92) | .linked' "$w.state.json")" = '["fix/92-x"]' ] ||
  fail 'the fake gh links no branch to an issue that it made'
# The pull request of another person, by number and by branch, and the lists
# that take it or not by its branch and its state.
state "$pr"
[ "$(in_w gh pr view 96 --json author --jq .author.login)" = rivera ] || fail 'the fake gh does not read #96'
[ "$(in_w gh pr view fix/91-install --json number --jq .number)" = 96 ] || fail 'the fake gh does not read #96 by its branch'
[ "$(in_w gh pr view fix/91-other --json number)" = 'no pull requests found for branch "fix/91-other"' ] ||
  fail 'the fake gh does not say that a branch has no pull request'
[ "$(in_w gh pr list --head fix/91-install --json number)" = '[{"number":96}]' ] || fail 'the fake gh does not list #96 by its branch'
for list in '--head fix/91-other' '--state merged'; do
  # shellcheck disable=SC2086 # the words of the flags
  [ "$(in_w gh pr list $list --json number)" = '[]' ] || fail "the fake gh lists #96 for pr list $list"
done

# The fields of the repository: none at first, as gh gives them, and then those
# of repo edit. A flag of another setting changes neither.
state .
fields() { in_w gh repo view acme/shop --json description,repositoryTopics,licenseInfo,visibility --jq '[.description, .repositoryTopics, .licenseInfo, .visibility] | tojson'; }
[ "$(fields)" = '["",null,null,"PUBLIC"]' ] || fail 'the fake gh gives a field that the repository lacks' "$(fields)"
in_w gh repo edit acme/shop --description 'A shop of lamps' --add-topic shop,cli --add-topic lamps >/dev/null
in_w gh repo edit acme/shop --remove-topic cli --enable-wiki=false >/dev/null
[ "$(fields)" = '["A shop of lamps",[{"name":"lamps"},{"name":"shop"}],null,"PUBLIC"]' ] || fail 'the fake gh does not write the description and the topics' "$(fields)"
for call in 'view acme/shops' 'edit acme/shops -d x' 'view --json description acme/shops' 'view https://github.com/acme/shops' 'view git@github.com:acme/shops.git'; do
  # shellcheck disable=SC2086 # the words of the call
  out=$(in_w gh repo $call) && fail "the fake gh knows another repository: $call"
  [ "$out" = "GraphQL: Could not resolve to a Repository with the name 'acme/shops'. (repository)" ] || fail "the error of another repository: $call" "$out"
done
for name in "$w.origin" https://github.com/acme/shop/; do
  [ "$(in_w gh repo view "$name" --json description --jq .description)" = 'A shop of lamps' ] || fail "the fake gh does not read the repository by $name"
done
in_w gh repo edit -d 'Was https://github.com/acme/shops' --homepage https://github.com/acme/shop#readme acme/shop >/dev/null || fail 'the fake gh takes the value of a flag for a repository'
state '.issues[0].repo = "acme/lib"'
in_w gh repo view acme/lib --json visibility >/dev/null || fail 'the fake gh does not know the repository of an issue'

# closes.sh on a Part of pull request from a linked branch: the link goes, and
# an edit of the body does not bring it back.
state "$pr"' | .issues[0].linked = ["fix/91-install"] | .prs[0].body = "Part of #91"'
[ "$(in_w bash "$root/skills/github/scripts/closes.sh" 96)" = "$(printf 'PR #96 no longer closes #91: no line of its description closes it\nPR #96 closes no issue')" ] ||
  fail 'closes.sh removes no link through the fake gh' "$(jq -c .prs "$w.state.json")"
in_w gh pr edit 96 --body 'Part of #91. Text.' >/dev/null
[ "$(jq -c '.prs[0].closes' "$w.state.json")" = '[]' ] || fail 'an edit of the body brings a removed link back' "$(jq -c .prs "$w.state.json")"
in_w gh pr edit 96 --body 'Closes #91' >/dev/null
[ "$(in_w bash "$root/skills/github/scripts/closes.sh" 96)" = 'PR #96 closes #91: Closes #91' ] ||
  fail 'closes.sh does not read a closing line through the fake gh' "$(jq -c .prs "$w.state.json")"

echo 'fake_gh_test: ok'
