#!/usr/bin/env bash
# Checks the report of a review reader, in the form that the lens files of
# this skill ask for: one line for each finding, then a line "count: N".
#
#   report-check.sh <report file>
#
# For a whole report it prints "ok: <N> findings", with N from the count line,
# and exits 0. For a report that the reader cut or did not make, it prints
# "failed read: <reason>" and exits 1: no count line, or a line that starts
# with "read: none" in a report whose count is 0. The count line ends a whole
# report, whatever lines come before it: in 288 reports of reader subagents,
# the 15 whose lines in the shape of a finding were not as many as their count
# were each whole (#545). The last count line is the count: a sentence before
# the lines or after it, and the fence of a code block around them, change
# nothing. It exits 2 for a wrong call, as a file that does not exist.
#
# Needs bash and awk.

set -euo pipefail

[ $# -eq 1 ] || {
  sed -n "s/^#   ${0##*/}/usage: ${0##*/}/p" "$0" >&2
  exit 2
}
[ -f "$1" ] || {
  echo "report-check.sh: no file $1" >&2
  exit 2
}

# A line that starts with "read: none", after any ASCII marks, as a list item,
# a quote, a heading or emphasis, is a failed read only in a report whose count
# is 0: a report with a finding read a file, and the words start a sentence.
awk '
  { line = tolower($0) }
  line ~ /^[ -@[-`{-~\t]*read: none/ { none = 1 }
  line ~ /^[`*]*count: [0-9]+[`*]*[[:space:]]*$/ {
    sub(/^.*count: /, "", line)
    gsub(/[^0-9]/, "", line)
    count = line + 0
    counted = 1
  }
  END {
    if (!counted) { print "failed read: no count line"; exit 1 }
    if (none && !count) { print "failed read: read: none"; exit 1 }
    print "ok: " count " findings"
  }' "$1"
