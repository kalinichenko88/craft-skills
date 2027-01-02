# Answers what plan.sh asks before it writes, from the records of read.sh,
# after graph.awk:
#
#   awk -F'\t' -f graph.awk -f plan.awk <variables> -
#
#   act=block|sub a=<n> b=<n>      the cycle that the new link would make
#   act=later n=<n> [parent=<p>]   the open issues outside Later that would
#                                  wait on n in Later
#   act=close m=<milestone>        the open issues of the milestone
#
# Nothing printed: the write can go.

END {
  init()
  if (act == "later") later()
  else if (act == "close") members()
  else cycle()
}

# block a b: a waits on b, and so does every loaded descendant of a.
# sub a b: a waits on its new sub-issue b, and b and its descendants wait on
# the open blockers of a. It adds every such edge, then, for each added edge
# u -> v in turn, prints the chain #u → #v → … → #u when v reaches u, or that
# an issue would wait on itself through a.
function cycle(   d, i, j, k, nw, seen, w) {
  c = 0
  add(a, b)
  if (act == "block") {
    k = family(a, d)
    for (i = 2; i <= k; i++) add(d[i], b)
  } else {
    nw = waits(a, w)
    k = family(b, d)
    for (i = 1; i <= k; i++) for (j = 1; j <= nw; j++)
      if (w[j] ~ /^#/ && (substr(w[j], 2) in istitle)) add(d[i], substr(w[j], 2))
  }
  for (i = 1; i <= c; i++) {
    if (eu[i] == ev[i]) {
      print "#" eu[i] " would wait on itself through #" a
      return
    }
    split("", seen)
    chain = ""
    if (path(ev[i], eu[i], seen)) {
      print "#" eu[i] " → #" ev[i] chain
      return
    }
  }
}

function add(u, v) { eu[++c] = u; ev[c] = v; edges[u] = edges[u] " " v }

# Fills out with n and its loaded descendants, n first; returns the count.
function family(n, out,   t, h, i) {
  split("", out)
  t = 1
  out[1] = n
  for (h = 1; h <= t; h++) for (i = 1; i <= isn; i++) if (ispar[islist[i]] == out[h]) out[++t] = islist[i]
  return t
}

# 1 when a chain of edges leads from one issue to the other, and it leaves
# the steps after from in chain. The caller empties seen first; it stops a
# cycle.
function path(from, to, seen,   k, i, e) {
  if (from in seen) return 0
  seen[from] = 1
  k = split(edges[from], e, " ")
  for (i = 1; i <= k; i++) if (e[i] == to || path(e[i], to, seen)) { chain = " → #" e[i] chain; return 1 }
  return 0
}

# Prints the issues that wait, through any chain, on n or on a sub-issue that
# goes into Later with it. A sub-issue with no milestone of its own takes its
# parent's, so it goes too. With parent, n is to become a sub-issue of it: n
# goes into Later only when the parent is in Later and n has no milestone of
# its own. A task in Later that an issue outside Later waits on is still
# offered, so each issue printed means the move would not put n off.
function later(   e, going, h, i, j, k, more, out, q, redges, seen, t, x) {
  if (parent != "" && (!mslater[ems(parent)] || (isms[n] in msorder))) return
  going[n] = 1
  for (more = 1; more; ) {
    more = 0
    for (i = 1; i <= isn; i++) {
      j = islist[i]
      if (!(j in going) && (ispar[j] in going) && !(isms[j] in msorder)) { going[j] = 1; more = 1 }
    }
  }
  # Every issue that waits on one of them, through any chain, also one through
  # a task in Later: the issues outside Later among them are printed.
  for (j in edges) {
    k = split(edges[j], e, " ")
    for (x = 1; x <= k; x++) redges[e[x]] = redges[e[x]] " " j
  }
  t = 0
  for (j in going) { seen[j] = 1; q[++t] = j }
  for (h = 1; h <= t; h++) {
    k = split(redges[q[h]], e, " ")
    for (x = 1; x <= k; x++) if (!(e[x] in seen)) { seen[e[x]] = 1; q[++t] = e[x] }
  }
  k = 0
  for (i = 1; i <= isn; i++) {
    j = islist[i]
    if ((j in seen) && !(j in going) && !mslater[ems(j)]) out[++k] = j + 0
  }
  if (k) print named(out, k)
}

# A sub-issue with no milestone counts in its parent's.
function members(   i, k, out) {
  k = 0
  for (i = 1; i <= isn; i++) if (ems(islist[i]) == m) out[++k] = islist[i] + 0
  if (k) print k " open issues: " named(out, k)
}

# The k issues of list by number, as #20 <title>, #21 <title>.
function named(list, k,   i, s) {
  sortnum(list, k)
  for (i = 1; i <= k; i++) s = append(s, ", ", "#" list[i] " " istitle[list[i]])
  return s
}
