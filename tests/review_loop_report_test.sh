#!/usr/bin/env bash
# Runs the review-loop skill's report-check.sh on reports that the test
# writes: a whole report passes with its count of findings, and a report that
# the reader cut, or that read nothing, is a failed read.

# shellcheck disable=SC2016 # the backticks are Markdown's
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
script=$root/skills/review-loop/scripts/report-check.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fail() {
  printf 'FAIL: %s\n' "$1"
  [ -z "${2:-}" ] || printf '%s\n' "$2"
  exit 1
}
# report <name> <exit> <stdout> <line>...: the script on a report of these lines.
report() {
  local name=$1 want_code=$2 want=$3 code=0 got
  shift 3
  if [ $# -gt 0 ]; then printf '%s\n' "$@" >"$tmp/report"; else : >"$tmp/report"; fi
  got=$(bash "$script" "$tmp/report" 2>&1) || code=$?
  [ "$code" = "$want_code" ] && [ "$got" = "$want" ] ||
    fail "$name" "$(printf 'want: exit %s, %s\ngot:  exit %s, %s' "$want_code" "$want" "$code" "$got")"
}

one='a.sh:2 | the check of the build is gone | a file in src/ that imports from tests/'
two='lib/b.py:14 | the retry adds the row twice | a second run after a failed comment'

report 'two finding lines and their count pass' 0 'ok: 2 findings' "$one" "$two" 'count: 2'
report 'blank lines after the count line change nothing' 0 'ok: 2 findings' "$one" "$two" 'count: 2' '' ''
report 'a report with no finding passes' 0 'ok: 0 findings' 'count: 0'
report 'a report with no count line is a failed read' 1 'failed read: no count line' "$one" "$two"
# A reader on Opus wrote what it could not run after its count line: the
# report is whole.
report 'a sentence after the count line changes nothing' 0 'ok: 1 findings' \
  "$one" 'count: 1' 'I could not run the tests: this session needs approval for each command.'
report 'an empty report is a failed read' 1 'failed read: no count line'

# The count line ends a whole report, whatever lines come before it (#545).
# In 288 reports of reader subagents, 15 had another number of lines in the
# shape of a finding than their count, and each of the 15 was whole.
# A list item of the docs lens that quotes a shell pipeline after a path:line,
# at the review of #456.
report 'a list item that quotes a pipeline after a path:line is no finding' 0 'ok: 2 findings' \
  "$one" "$two" 'Command runs:' \
  "- I copied the pin check of tests/rules_test.sh:87 (\`sed 's/^#//' | tr -s '[:space:]' ' ' | grep -qF\`) into a \`mktemp -d\` folder and ran it there:" \
  'count: 2'
# The not-run lines of the docs lens, in the shape of a finding, at the review
# of #547.
report 'a not-run line in the shape of a finding is no finding' 0 'ok: 1 findings' \
  'Flow | .claude/skills/infographic/SKILL.md:56-66 | Step 4 checks a file that step 3 does not write. | Step 3 runs codex with -o to another path.' \
  'not run | skills/review-loop/scripts/time-limit.sh:24 and skills/review-loop/scripts/codex-review.sh:72 | I did not run the scripts, because they are project code.' \
  'not run | skills/product/SKILL.md:156, skills/debt/SKILL.md:164 | No command of the range runs them.' \
  'count: 1'
# The shapes below are rewritten from reports on private repositories, with
# neutral names.
report 'a count one short of the finding lines passes with its count' 0 'ok: 1 findings' "$one" "$two" 'count: 1'
report 'a finding of a missing test with a path and no line passes' 0 'ok: 2 findings' \
  "Missing | src/settings.test.ts:46 | No test sends the profile form. | Change the body of the request and every test passes." \
  "Missing | src/settings.test.ts | The save failure of the form has no test. | Delete the block that shows it and every test passes." \
  'count: 2'
report 'a finding that goes on to a second line passes' 0 'ok: 2 findings' \
  "$one" 'tests/eval.sh:95,104 | A `run: |` block is split into lines, and each line runs as its own command.' \
  'The checks test covers only blocks of one-line commands. | A step with an option on its second line fails.' \
  'count: 2'
report 'a finding with no path passes' 0 'ok: 2 findings' \
  'candidate | 1 | The positive sample sets a zero value that means no retry. | The judge line says a zero value means the default.' \
  "$one" 'count: 2'
report 'a reader that read no file of the range is a failed read' 1 'failed read: read: none' \
  'read: none | the range is empty' 'count: 0'
# A reader marks a line as it marks the others: with backticks, a number of a
# list, or a capital letter.
report 'read: none between backticks is a failed read' 1 'failed read: read: none' \
  '`read: none | the range is empty`' '`count: 0`'
report 'read: none as an item of a numbered list is a failed read' 1 'failed read: read: none' \
  '1. read: none | no diff' 'count: 0'
report 'Read: none with a capital is a failed read' 1 'failed read: read: none' 'Read: none | no diff' 'count: 0'
report 'read: none with its reason as words is a failed read' 1 'failed read: read: none' \
  'read: none because the range is empty' 'count: 0'
report 'read: none behind a heading mark is a failed read' 1 'failed read: read: none' '## read: none | no diff' 'count: 0'
# A sentence that holds the words after other words is no such line, in each
# script.
report 'a sentence that holds the words read: none is no such line' 0 'ok: 0 findings' \
  'The lens says to return read: none for an empty range, and this range has files.' 'count: 0'
report 'a sentence in another script that holds the words is no such line' 0 'ok: 0 findings' \
  'Линза просит вернуть read: none для пустого диапазона, а в этом диапазоне есть файлы.' 'count: 0'
# A report with a finding read a file: there the words start a sentence.
report 'a line that starts with the words in a report with a finding is a sentence' 0 'ok: 1 findings' \
  '`read: none` does not apply here: I read all 14 files of the range.' 'Read: none of the files is outside the range.' \
  "$one" 'count: 1'
# With no finding, the check cannot tell that sentence from a reader that read
# nothing: one more read costs less than a round that read nothing.
report 'a line that starts with the words in a report with no finding is a failed read' 1 'failed read: read: none' \
  '`read: none` does not apply here: I read all 14 files of the range.' 'count: 0'
report 'a count line with a capital is a count line' 0 'ok: 1 findings' "$one" 'Count: 1'
report 'a count line that ends with a carriage return is a count line' 0 'ok: 1 findings' "$one" $'count: 1\r'
report 'a quoted count in a note after the count line is not the count' 0 'ok: 1 findings' \
  "$one" 'count: 1' '> count: 0 would be the answer for an empty range.' '- count: 0'
# A reader on Opus put its lines into a code block, with a sentence before it.
report 'a report inside a code block, after a sentence, passes' 0 'ok: 1 findings' \
  'I could not run the compiler: the findings come from reading.' '```' "$one" 'count: 1' '```'
# A reader on Opus put each of its lines between two backticks.
report 'a count line between backticks or asterisks is a count line' 0 'ok: 1 findings' "\`$one\`" '`count: 1`'
report 'a count line between asterisks is a count line' 0 'ok: 1 findings' "$one" '**count: 1**'

code=0
bash "$script" >"$tmp/out" 2>"$tmp/err" || code=$?
[ "$code" = 2 ] || fail 'no argument is a usage error' "exit $code"
grep -qxF 'usage: report-check.sh <report file>' "$tmp/err" ||
  fail 'the usage error prints the usage line' "$(cat "$tmp/err")"
code=0
bash "$script" "$tmp/nosuch" >"$tmp/out" 2>"$tmp/err" || code=$?
[ "$code" = 2 ] || fail 'a file that does not exist is a wrong call' "exit $code"

echo 'review_loop_report_test: ok'
