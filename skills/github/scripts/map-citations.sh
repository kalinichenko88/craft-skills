#!/usr/bin/env bash
# After a squash merge, gives the new line of each path:line citation in the
# open issues of the repository: it maps the line through the diff of the
# merge, from its parent to the merge commit. It reads the body of every open
# issue from GitHub, as a file of collect.sh stops at a limit. It appends the
# section "== Lines after the merge" to <file>, a file of collect.sh, and
# prints it. Run it in a checkout of the repository that holds the merge
# commit, as after git fetch origin.
# When the merge deleted or renamed a file that an open issue names, it then
# prints the section "== Lines that name a file ...", with each such line and
# the new path of a renamed file. That one does not go into <file>: the agent
# that runs the script reads it, with no scout, as a scout misses lines (#724).
# It only reads: no command here changes GitHub, git or any file but <file>.
#
#   map-citations.sh <file> <pr>
#
# A citation is path:N or path:N-M in the body of an open issue, or a short
# :N after a path of its paragraph, list item or table row. In a list, as
# path:12,20-22, each part is one. The words "lines 12 and 20-22" are two when
# the last path before them is of a file that the merge changed. In prose, they
# can be of another file, as in "line 12 of b.ts", or a count: they get no path,
# as "line 12 after a.ts".
# A path is a file of the merge's parent or one that the merge added, as
# written or by its last parts, as read.ts for src/parser/read.ts. Each
# citation of a file that the merge changed gets one line: holds, moved to its
# new lines, changed, when a hunk changes a cited line or adds a line inside a
# cited range, or when the merge added the file, or past the end, when the
# file has no such line at the merge's parent. A citation that can be of such
# a file gets a line too: no path, a short :N with no path before it or a line
# in words, or several files, a path that more than one file has. A reader finds the file of
# these two, so with one of them the section starts with the files that the
# merge changed.
# The section gives no line to the other citations:
# - of a file that the merge did not change, or of another repository, with
#   each short :N after it;
# - in a code block;
# - of an older commit: on a line that names one, in a list item or a table row
#   under such a line, as "At 3f2a1c9:", or anywhere under a first paragraph
#   that says "at 3f2a1c9" or "describes 3f2a1c9". Such a paragraph holds for
#   the body, or for its own "## Also:" section. A commit in other words, as
#   the version of a plugin, dates no line under it.
# A line that names a deleted or a renamed file is one of the title or the
# body, with a line number after the path or with none. It is left out in a
# code block, and for a short path that another file has too, as README.md.
# A line at an older commit stays in: "at 3f2a1c9" dates the lines of a file,
# and not the ask to change it. A line that says itself that the file is gone
# stays in too: no word tells the two apart.
#
# Needs bash, gh, git and awk: the filter of gh's JSON is gh's own --jq.

set -euo pipefail

usage() {
  sed -n "s/^#   ${0##*/}/usage: ${0##*/}/p" "$0" >&2
  exit 2
}

[ $# -eq 2 ] && [[ ${2#\#} =~ ^[0-9]+$ ]] || usage
file=$1 pr=${2#\#}
[ -f "$file" ] || { echo "$file is no file: give the path that collect.sh printed" >&2; exit 1; }

merge=$(gh pr view "$pr" --json mergeCommit --jq '.mergeCommit.oid // empty')
[ -n "$merge" ] || { echo "PR #$pr has no merge commit: it is not merged" >&2; exit 1; }
git cat-file -e "$merge^{commit}" 2>/dev/null ||
  { echo "this directory is not a checkout that holds the merge commit $merge of PR #$pr: run the script in one, after git fetch origin" >&2; exit 1; }

tmp=${TMPDIR:-/tmp}
tmp=$(mktemp -d "${tmp%/}/map-citations.XXXXXX")
# bash 3.2 runs this trap with $? at 0 when set -u stops the script, so a run
# passes only when it set finished at its end.
clean() {
  local code=$?
  [ "$code" != 0 ] || [ -n "${finished:-}" ] || code=1
  rm -rf "$tmp"
  exit "$code"
}
finished=
trap clean EXIT
hunks() {
  git -c core.quotePath=false diff "$1" --no-renames --no-color --no-ext-diff \
    --src-prefix=a/ --dst-prefix=b/ "$merge^" "$merge"
}
hunks -U0 >"$tmp/diff"
{
  git -c core.quotePath=false ls-tree -r --name-only "$merge^"
  git -c core.quotePath=false diff --no-renames --diff-filter=A --name-only "$merge^" "$merge"
} >"$tmp/files"
# With all of its lines as context, a file has one hunk: its old count is the
# number of lines at the parent.
hunks -U99999999 >"$tmp/whole"
git -c core.quotePath=false diff -M --diff-filter=DR --name-status "$merge^" "$merge" >"$tmp/gone"
# Without --search, gh pages past 1,000: the limit only has to be high. A body
# line that starts as an entry gets a space.
gh issue list --state open --limit 100000 --json number,title,labels,body --jq '.[]
  | ("==> #\(.number) \(.title)\([.labels[].name] | if length > 0 then " [" + join(", ") + "]" else "" end) open" | gsub("[\r\n]"; " ")),
    (.body | gsub("\r"; "") | split("\n")[] | if startswith("==> ") then " " + . else . end)' >"$tmp/issues"

# ponytail: a short :N takes the nearest path before it, so in a line that
# pairs two paths, as "a.sh:1 and :2: b.md:3; :4: :5", :4 goes to b.md. When
# b.md changed, :4 gets a line all the same: a holds changes no text, and the
# agent checks each line that moved before it corrects one.
section=$(PR=$pr NAMED=$tmp/named LC_ALL=C awk '
  function mark(p) { changed[p] = 1; names = names "  " p "\n" }
  # The hunks of each old path: the first old line, the old count, the new count.
  FILENAME == ARGV[1] {
    if (/^diff --git /) { head = 1; path = ""; next }
    if (head && /^--- /) { path = $0 == "--- /dev/null" ? "" : substr($0, 7); if (path != "") mark(path); next }
    if (head && /^\+\+\+ / && path == "") { mark(substr($0, 7)); next }
    if (/^@@ /) head = 0
    if (/^@@ / && path != "") {
      split($2, o, ","); split($3, w, ",")
      k = ++hunks[path]
      ha[path, k] = substr(o[1], 2) + 0
      hb[path, k] = (2 in o) ? o[2] + 0 : 1
      hd[path, k] = (2 in w) ? w[2] + 0 : 1
    }
    next
  }
  # The last line of each old path.
  FILENAME == ARGV[2] {
    if (/^diff --git /) { head = 1; path = "" }
    else if (head && /^--- /) path = substr($0, 7)
    else if (head && /^@@ /) { head = 0; split($2, o, ","); last_line[path] = substr(o[1], 2) + ((2 in o) ? o[2] : 1) - 1 }
    next
  }
  # The files of the parent and the ones that the merge added, and each tail
  # of a path after a slash.
  FILENAME == ARGV[3] {
    is[$0] = 1
    s = $0
    while ((i = index(s, "/")) > 0) { s = substr(s, i + 1); tail[s]++; tailof[s] = $0; if ($0 in changed) tailchanged[s] = 1 }
    next
  }
  # What the merge did to each path that it took away: D <old> or R100 <old> <new>.
  FILENAME == ARGV[4] {
    split($0, g, "\t")
    gone[g[2]] = g[2] (g[3] == "" ? " is deleted" : " is now " g[3])
    next
  }
  # One of those files, "?" for a tail that several files share, or "".
  function resolve(p) {
    sub(/^\.\//, "", p)
    if (p in is) return p
    if (p in tail) return tail[p] == 1 ? tailof[p] : "?"
    return ""
  }
  function commit(s,   n, w, i) {
    n = split(s, w, /[^0-9A-Za-z]+/)
    for (i = 1; i <= n; i++)
      if (length(w[i]) >= 7 && length(w[i]) <= 40 && w[i] !~ /[^0-9a-f]/ && w[i] ~ /[0-9]/ && w[i] ~ /[a-f]/) return 1
    return 0
  }
  # The line says which commit its lines are at.
  function dates(s) {
    while (match(s, /(^|[^A-Za-z])([Aa]t|describes?) `?[0-9A-Za-z]+/)) {
      if (commit(substr(s, RSTART, RLENGTH))) return 1
      s = substr(s, RSTART + RLENGTH)
    }
    return 0
  }
  function touched(p, s, e,   k, a, b) {
    for (k = 1; k <= hunks[p]; k++) {
      a = ha[p, k]; b = hb[p, k]
      if (b > 0 && a <= e && a + b - 1 >= s) return 1
      if (b == 0 && a >= s && a < e) return 1
    }
    return 0
  }
  function shift(p, x,   k, a, b, off) {
    off = 0
    for (k = 1; k <= hunks[p]; k++) {
      a = ha[p, k]; b = hb[p, k]
      if (b == 0 && x <= a) break
      if (b > 0 && x < a) break
      off += hd[p, k] - b
    }
    return off
  }
  # from is the path of the citation, its own or the last one before it: ""
  # with none, "-" after a path of another repository. words is 1 for a line
  # given in words.
  function cite(path, lines, from, words,   r, i, s, e, ns, ne, res, line) {
    if (from == "-") return
    sub(/^\.\//, "", from)
    r = resolve(from)
    if (r == "?" ? !(from in tailchanged) : r != "" && !(r in changed)) return
    if (words && r == "") return
    s = e = lines
    if ((i = index(lines, "-")) > 0) { s = substr(lines, 1, i - 1); e = substr(lines, i + 1) }
    s += 0; e += 0
    if (r == "" || words) { res = "no path"; unsure = 1 }
    else if (r == "?") { res = "several files"; r = from; unsure = 1 }
    else if (!(r in last_line)) res = "changed" # the merge added the file
    else if (e > last_line[r]) res = "past the end"
    else if (touched(r, s, e)) res = "changed"
    else {
      ns = s + shift(r, s); ne = e + shift(r, e)
      res = ns == s ? "holds" : "moved to " path ":" ns (e != s ? "-" ne : "")
    }
    line = "  " (words ? "line" (e != s ? "s " : " ") lines " after " from : path ":" lines (path == "" && r != "" ? " (" r ")" : "")) " — " res
    if ((num, line) in seen) return
    seen[num, line] = 1
    if (!shown) { out = out hdr "\n"; shown = 1 }
    out = out line "\n"
    count++
  }
  # Adds text, the line that scan() read last, when it names such a path.
  function name(text) {
    if (named == "") return
    if (!headed) { all = all hdr "\n"; headed = 1 }
    all = all "  " named ": " text "\n"
    names_count++
  }
  function scan(s,   tok, path, lines, r, words, list, part) {
    named = ""
    gsub(/\342\200\223/, "-", s) # an en dash
    # "lines 9-11 and 20" is read as lines:9-11 and 20.
    while (match(s, /(^|[^A-Za-z0-9_.\/:-])[Ll]ines? [0-9]/))
      s = substr(s, 1, RSTART + RLENGTH - 3) ":" substr(s, RSTART + RLENGTH - 1)
    # After a slash, a path can hold the marks of a route: app/(shop)/[id]/@tab
    # and routes/+page.svelte.
    while (match(s, /([A-Za-z0-9_.\/:-]|\/[@+]|\/\[+[A-Za-z0-9_.-]+\]+|\/\([A-Za-z0-9_.-]+\))+/)) {
      tok = substr(s, RSTART, RLENGTH)
      s = substr(s, RSTART + RLENGTH)
      lines = ""
      if (match(tok, /:[0-9]+(-[0-9]+)?/)) {
        path = substr(tok, 1, RSTART - 1)
        lines = substr(tok, RSTART + 1, RLENGTH - 1)
      } else {
        path = tok
        sub(/[.:-]+$/, "", path)
      }
      words = lines != "" && path ~ /^[Ll]ines?$/
      if (words) path = ""
      list = words ? "^(,|, | and |, and )[0-9]+(-[0-9]+)?" : "^,[0-9]+(-[0-9]+)?"
      if (path != "") {
        r = resolve(path)
        if (r == "") { if (lines != "") last = "-"; continue }
        last = path
        if (r in gone && index(", " named ", ", ", " gone[r] ", ") == 0) named = named (named == "" ? "" : ", ") gone[r]
      }
      if (lines == "") continue
      if (!sha) cite(path, lines, last, words)
      while (match(s, list)) {
        part = substr(s, 1, RLENGTH)
        s = substr(s, RLENGTH + 1)
        sub(/^[^0-9]+/, "", part)
        if (!sha) cite("", part, last, words)
      }
    }
  }
  # The bodies of the open issues.
  /^==> / { num = $2; hdr = substr($0, 5); shown = 0; fence = 0; last = ""; leadsha = 0; dated = 0; opening = 1
    headed = 0; title = hdr; sub(/^#[0-9]+ /, "", title); sha = 1; scan(title); name("the title"); last = ""; next }
  /^ *(```|~~~)/ { fence = !fence; next }
  fence { next }
  # A paragraph, a list item and a table row start with no path. An item and a
  # row take the commit of the line that opens their list or table. opening is
  # 1 before the first paragraph of a body or of an "## Also:" section, and 2
  # in it.
  /^[ \t]*$/ { last = ""; if (opening == 2) opening = 0; next }
  {
    if (/^## Also:/) { opening = 1; dated = 0 }
    else if (/^#+ /) { if (opening == 2) opening = 0 }
    else if (opening) { opening = 2; if (dates($0)) dated = 1 }
    item = /^ *(([-*+]|[0-9]+[.)]) |\|)/
    if (item) last = ""
    sha = dated || commit($0) || (item && leadsha)
    scan($0)
    name($0)
    if (!item && !/^  /) leadsha = sha
  }
  END {
    printf "== Lines after the merge of PR #%s\n\n", ENVIRON["PR"]
    if (unsure) printf "The files that the merge changed:\n%s\n", names
    printf "%s", (out == "" ? "none\n" : out)
    printf "== end: %d citations\n", count
    if (all != "") printf "\n== Lines that name a file that the merge of PR #%s deleted or renamed\n\n%s== end: %d lines\n", ENVIRON["PR"], all, names_count >ENVIRON["NAMED"]
  }' "$tmp/diff" "$tmp/whole" "$tmp/files" "$tmp/gone" "$tmp/issues")
printf '\n%s\n' "$section" >>"$file"
echo "$section"
[ ! -e "$tmp/named" ] || cat "$tmp/named"
finished=1
