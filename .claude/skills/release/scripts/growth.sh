#!/usr/bin/env bash
# Prints what the repository gained in the commits after a ref, for the step
# of the release that asks what the growth bought:
#   - the net lines by the type of the commit and the kind of file;
#   - the ten places that gained the most lines: a file, or one folder of
#     tests/fixtures/;
#   - the text of each skill that changed, in bytes, with the new skills apart;
#   - copies: tracked files with the same content, above 200 bytes;
#   - documents with no name: files under docs/ whose file name no other
#     tracked file holds, but the designs of docs/craft/specs/, which PDR
#     0025 keeps.
# The last two read the whole tree, and say which files came after the ref:
# those that are so at HEAD and were not so at the ref, and of the copies
# only a file that the commits added or changed. The script judges nothing:
# no number here is a limit, and it exits with 0 whatever it finds.
#
#   growth.sh <ref>
#
# <ref> is a tag or a commit that HEAD holds, as v2.14.0: for another ref
# the script exits with 2. The script reads the two commits
# through git, not the working tree, so it runs from any directory of a
# checkout. The kinds: text is rules.md and each .md under skills/ but a
# README.md; scripts is the rest of skills/ and hooks/; tests and fixtures
# split tests/; docs is docs/, each other README.md and the .md files at the
# root; other is the rest. A subject with no type of craft:github counts as
# other, and a binary file counts in no line. The design is
# docs/craft/specs/2026-12-28-release-growth-report-design.md.
#
# Needs bash, git and awk.

set -euo pipefail

[ $# -eq 1 ] || {
  sed -n "s/^#   ${0##*/}/usage: ${0##*/}/p" "$0" >&2
  exit 2
}
cd "$(git rev-parse --show-toplevel)"
# core.quotePath=false keeps a non-ASCII path as it is, not as "\320...", and
# color.ui=false keeps the colours of a person's configuration out.
# ponytail: a path with a quote, a backslash, a tab or a newline still comes
# out quoted, and counts under that name. In the names, where git grep gives
# a path as it is, a tab or a newline in a path breaks its record. -z and
# NUL records in each part if one turns up.
# ponytail: a move is not followed, so a moved file counts as new lines, and
# as a new copy or a new document with no name: 2 of the 38 release windows
# up to 2026-12-28 moved a file, one each; -M and a map of the moves if a
# release moves a folder.
# ponytail: a document is named by its file name alone, so two documents with
# one file name count as one name, and a longer name that ends with it counts
# too; the path from the root if such a document hides.
g() { git -c core.quotePath=false -c color.ui=false "$@"; }
# One SHA for each end: a fetch during the run moves a name.
from=$(g rev-parse --verify -q --end-of-options "$1^{commit}") || {
  echo "${0##*/}: $1 is no commit of this repository" >&2
  exit 2
}
head=$(g rev-parse --verify 'HEAD^{commit}')
# The commits come from the ref to HEAD, and the trees are the two ends: they
# give one window only when HEAD holds the ref.
g merge-base --is-ancestor "$from" "$head" || {
  echo "${0##*/}: $1 is no ancestor of HEAD" >&2
  exit 2
}
old=$(g ls-tree -r -l "$from")
new=$(g ls-tree -r -l "$head")

# names <commit> <its tree>: each place in the commit that holds the file name
# of a file under docs/, as <commit>:<path>, a tab and the name. One call for
# all the names. git grep exits with 1 when no name is there: that is no error.
names() {
  local list
  list=$(awk -F'\t' '$2 ~ /^docs\// { sub(/.*\//, "", $2); print $2 }' <<<"$2" | LC_ALL=C sort -u)
  [ -z "$list" ] ||
    g grep --no-color --no-line-number --no-column -z -I -o -F -f - "$1" -- . <<<"$list" | tr '\0' '\t' ||
    [ $? -eq 1 ]
}

{
  echo '== log'
  g log --no-merges --no-renames --numstat --format='@%s' "$from..$head"
  echo '== diff'
  g diff --no-renames --numstat "$from" "$head"
  echo '== old'
  printf '%s\n' "$old"
  echo '== new'
  printf '%s\n' "$new"
  echo '== names old'
  names "$from" "$old"
  echo '== names new'
  names "$head" "$new"
} | LC_ALL=C awk -F'\t' -v ref="$1" -v sha="$head" '
  function kind(p) {
    if (p == "rules.md") return "text"
    if (p ~ /^skills\//) {
      if (p !~ /\.md$/) return "scripts"
      return p ~ /\/README\.md$/ ? "docs" : "text"
    }
    if (p ~ /^hooks\//) return "scripts"
    if (p ~ /^tests\/fixtures\//) return "fixtures"
    if (p ~ /^tests\//) return "tests"
    if (p ~ /^scenarios\//) return "scenarios"
    if (p ~ /^docs\// || p ~ /\/README\.md$/ || p ~ /^[^\/]*\.md$/) return "docs"
    return "other"
  }
  # A fixture is a tree of files: its folder is one place.
  function place(p,    q) {
    if (p !~ /^tests\/fixtures\/[^\/]+\//) return p
    q = substr(p, 16); sub(/\/.*/, "", q)
    return "tests/fixtures/" q "/"
  }
  function skill(p) {
    if (p == "rules.md") return p
    sub(/^skills\//, "", p); sub(/\/.*/, "", p)
    return p
  }
  function base(p) { sub(/.*\//, "", p); return p }
  function dir(p) { sub(/\/[^\/]*$/, "", p); return p }
  # top(v, done): the key of v with the largest value that is not in done, and
  # of equal values the smallest key; "" when none is left.
  function top(v, done,    k, best) {
    best = ""
    for (k in v) {
      if (k in done) continue
      if (best == "" || v[k] > v[best] || (v[k] == v[best] && k < best)) best = k
    }
    return best
  }
  # order(a, out): the keys of a into out[1..n], the smallest first; gives n.
  function order(a, out,    k, n, i, j, t) {
    n = 0
    for (k in a) out[++n] = k
    for (i = 2; i <= n; i++) {
      t = out[i]
      for (j = i - 1; j >= 1 && out[j] > t; j--) out[j + 1] = out[j]
      out[j + 1] = t
    }
    return n
  }
  # leaf(s, meta, p): one file of the tree of side s, old or new.
  function leaf(s, meta, p,    m) {
    split(meta, m, " ")
    if (m[2] != "blob" || m[1] == "120000") return
    if (kind(p) == "text") text[s, skill(p)] += m[4]
    if (p ~ /^docs\// && p !~ /^docs\/craft\/specs\//) {
      docsize[s, p] = m[4]
      if (s == "new") doc[p] = 1
    }
    if (m[4] + 0 <= 200) return
    blob[s, p] = m[3]; files[s, m[3]]++
    if (s == "old") return
    # git gives the paths in order, so the first three are the smallest.
    if (files[s, m[3]] == 1) { first[m[3]] = p; size[m[3]] = m[4] }
    if (files[s, m[3]] <= 3) some[m[3]] = some[m[3]] " " p
  }
  # lone(s, p): no file of side s but p itself holds the file name of p.
  function lone(s, p,    b) {
    b = base(p)
    return holders[s, b] + 0 == 0 || (holders[s, b] == 1 && sole[s, b] == p)
  }
  # copy(s, p): another file of side s has the content of p.
  function copy(s, p) { return ((s, p) in blob) && files[s, blob[s, p]] > 1 }

  BEGIN {
    split("feat fix refactor test docs chore ci other", types, " ")
    split("text scripts tests fixtures scenarios docs other", kinds, " ")
    for (i = 1; i <= 8; i++) known[types[i]] = 1
  }
  /^== (log|diff|old|new|names old|names new)$/ { part = substr($0, 4); next }
  part == "log" {
    if ($0 ~ /^@/) {
      t = substr($0, 2)
      sub(/[(:!].*/, "", t)
      if (!(t in known)) t = "other"
      commits[t]++; all++
    } else if (NF == 3 && $1 != "-") {
      net[t, kind($3)] += $1 - $2
    }
    next
  }
  part == "diff" { if (NF == 3 && $1 != "-") grew[place($3)] += $1 - $2; next }
  part == "old" || part == "new" { if (NF == 2) leaf(part, $1, $2); next }
  NF == 2 {
    # <commit>:<path>, a tab and the name.
    s = substr(part, 7); p = substr($1, length(sha) + 2)
    if ((s, $2, p) in seen) next
    seen[s, $2, p] = 1; holders[s, $2]++; sole[s, $2] = p
  }
  END {
    printf "Growth %s..HEAD at %s, %d commits\n", ref, substr(sha, 1, 7), all

    print "\n== net lines by the type of the commit and the kind of file"
    printf "%-9s %7s", "type", "commits"
    for (j = 1; j <= 7; j++) printf " %9s", kinds[j]
    printf "\n"
    for (i = 1; i <= 8; i++) {
      t = types[i]
      if (!(t in commits)) continue
      printf "%-9s %7d", t, commits[t]
      for (j = 1; j <= 7; j++) { printf " %9d", net[t, kinds[j]]; sum[j] += net[t, kinds[j]] }
      printf "\n"
    }
    printf "%-9s %7d", "total", all
    for (j = 1; j <= 7; j++) printf " %9d", sum[j]
    printf "\n"

    print "\n== the places that gained the most lines"
    for (i = 0; i < 10; i++) {
      k = top(grew, taken)
      if (k == "" || grew[k] <= 0) break
      taken[k] = 1
      printf "%+8d  %s\n", grew[k], k
    }
    for (k in grew) if (!(k in taken) && grew[k] > 0) { more++; rest += grew[k] }
    if (more) printf "and %d more places with %+d\n", more, rest
    if (i == 0) print "none"

    print "\n== the text of each skill that changed, in bytes"
    for (k in text) { split(k, at, SUBSEP); skills[at[2]] = 1 }
    c = order(skills, list)
    for (i = 1; i <= c; i++) {
      k = list[i]; o = text["old", k] + 0; h = text["new", k] + 0
      if (o == h) continue
      if (o == 0) { fresh += h; printf "%-24s %7s -> %7d\n", k, "new", h }
      else if (h == 0) { gone += o; printf "%-24s %7d -> %7s\n", k, o, "gone" }
      else { change += h - o; printf "%-24s %7d -> %7d  (%+d)\n", k, o, h, h - o }
    }
    printf "new skills %d, change of the old ones %+d, removed %d\n", fresh, change, gone

    print "\n== copies: tracked files with the same content, above 200 bytes, on the whole tree"
    for (b in first) if (files["new", b] > 1) {
      groups++; extra += files["new", b] - 1
      waste[first[b]] = (files["new", b] - 1) * size[b]; bytes += waste[first[b]]
    }
    for (k in blob) {
      split(k, at, SUBSEP)
      p = at[2]
      if (at[1] != "new" || !copy("new", p) || copy("old", p)) continue
      # An old file with a new twin did not change: the twin came, not it.
      if (!((("old", p) in blob) && blob["old", p] == blob["new", p])) { came[place(p)]++; became++ }
    }
    printf "groups %d, extra files %d, bytes in them %d; files that became a copy after %s: %d\n", groups, extra, bytes, ref, became
    while ((k = top(came, told)) != "") { told[k] = 1; printf "after %s: %d in %s\n", ref, came[k], k }
    for (i = 0; i < 5; i++) {
      k = top(waste, shown)
      if (k == "") break
      shown[k] = 1; b = blob["new", k]
      printf "%8d extra bytes, %d equal files:%s", waste[k], files["new", b], some[b]
      if (files["new", b] > 3) printf " and %d more", files["new", b] - 3
      printf "\n"
    }

    print "\n== documents with no name: files under docs/ but docs/craft/specs/, whose file name no other tracked file holds"
    for (p in doc) if (lone("new", p)) {
      lonely++; lonebytes += docsize["new", p]; folder[dir(p) "/"]++
      if (!((("old", p) in docsize) && lone("old", p))) late[p] = 1
    }
    c = order(late, list)
    printf "files %d, bytes %d; files that became one after %s: %d\n", lonely, lonebytes, ref, c
    for (i = 1; i <= c; i++) printf "after %s: %s\n", ref, list[i]
    while ((k = top(folder, counted)) != "") { counted[k] = 1; printf "%8d  %s\n", folder[k], k }
  }
'
