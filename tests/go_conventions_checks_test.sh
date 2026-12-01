#!/usr/bin/env bash
# Checks tests/go_conventions_rules.txt, the inventory of the candidate rules
# of the Go conventions document. Each line that is not a comment has 7 fields
# split by a tab: a unique id; a kind, choice, practice or open; a file of the
# skill; a check, judge, script:<name>, or lint:<name> with a linter or a
# formatter that skills/go-conventions/golangci.yml enables; its tasks or none;
# its result; and its rule. A line whose result is out <reason> has the tasks
# none, and its lint:<name> can name a linter that the config no longer enables.
# First checks the shape check on a file with one fault in each bad line, then
# the inventory.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fail() { printf 'FAIL: %s\n%s\n' "$1" "$2"; exit 1; }

# shape <rules>: prints each fault of the inventory <rules> as
# "<line>: <fault>", and exits 1 when there is one. The names of the linters
# and the formatters come from the items under linters.enable and
# formatters.enable of golangci.yml.
shape() {
  awk -F '\t' '
    function fault(text) { print FNR ": " text; bad = 1 }
    function tasks(list,   n, i, part, seen) {
      n = split(list, part, ",")
      if (n == 0) { fault("the tasks are empty"); return }
      for (i = 1; i <= n; i++) {
        if (part[i] !~ /^(service|client|cli|library|release)$/) {
          fault("the tasks " list " are not a list of service, client, cli, library and release")
          return
        }
        if (part[i] in seen) { fault("the tasks " list " name " part[i] " twice"); return }
        seen[part[i]] = 1
      }
    }
    FNR == NR {
      if ($0 ~ /^[a-z]/) { top = $0; sub(/:.*/, "", top); key = "" }
      else if ($0 ~ /^  [a-z]/) { key = $0; sub(/^ +/, "", key); sub(/:.*/, "", key) }
      else if ($0 ~ /^    - / && key == "enable" && (top == "linters" || top == "formatters")) {
        name = $0; sub(/^    - /, "", name); sub(/[ #].*/, "", name); enabled[name] = 1
      }
      next
    }
    /^#/ { next }
    NF != 7 { fault("has " NF " fields, not 7"); next }
    {
      if ($1 !~ /^[a-z0-9]+(-[a-z0-9]+)*$/) fault("the id " $1 " is not lowercase words joined by hyphens")
      else if ($1 in line) fault("the id " $1 " is the id of line " line[$1] " too")
      else line[$1] = FNR
      if ($2 !~ /^(choice|practice|open)$/) fault("the kind " $2 " is not choice, practice or open")
      if ($3 !~ /^(SKILL|structure|program|tests|http|storage|concurrency|library|release)\.md$/)
        fault("the file " $3 " is not a file of the skill")
      out = ($6 ~ /^out /)
      if (out && $5 != "none") fault("an out line has the tasks " $5 ", not none")
      if ($4 ~ /^lint:/) {
        if (!out && !(substr($4, 6) in enabled)) fault("the check " $4 " names no linter or formatter that golangci.yml enables")
      } else if ($4 != "judge" && $4 !~ /^script:[a-z0-9]+(-[a-z0-9]+)*$/)
        fault("the check " $4 " is not judge, script:<name> or lint:<name>")
      if ($5 != "none") tasks($5)
      if ($6 != "" && $6 != "text" && $6 != "lint" &&
          $6 !~ /^kept ([0-9]|10)\/10 (service|client|cli|library|release) [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/ &&
          $6 !~ /^asked [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/ && $6 !~ /^out [^ ]/)
        fault("the result " $6 " is not empty, text, lint, kept <n>/10 <task> <date>, asked <date> or out <reason>")
      if ($7 == "") fault("the rule is empty")
    }
    END { exit bad }
  ' "$root/skills/go-conventions/golangci.yml" "$1"
}

# The known positive: lines 1 to 8 are right, and each later line has one
# fault. A linter and a formatter of golangci.yml are both right checks, and
# an out line can name a linter that the config no longer enables.
t=$'\t'
printf '%s\n' \
  "first${t}choice${t}SKILL.md${t}judge${t}service,cli${t}${t}A rule." \
  "# a comment${t}with${t}tabs" \
  "second${t}practice${t}tests.md${t}lint:errcheck${t}none${t}kept 3/10 service 2026-12-01${t}A rule." \
  "third${t}open${t}release.md${t}script:layout${t}none${t}out the person said no${t}A rule." \
  "fourth${t}open${t}http.md${t}lint:gofmt${t}client,library${t}asked 2026-12-01${t}A rule." \
  "fifth${t}practice${t}storage.md${t}judge${t}release,service${t}lint${t}A rule." \
  "sixth${t}choice${t}library.md${t}judge${t}library${t}text${t}A rule." \
  "gone${t}open${t}SKILL.md${t}lint:funlen${t}none${t}out the config no longer enables funlen${t}A rule." \
  "few${t}choice${t}SKILL.md${t}judge${t}service${t}A rule." \
  "Bad_Id${t}choice${t}SKILL.md${t}judge${t}service${t}${t}A rule." \
  "first${t}choice${t}SKILL.md${t}judge${t}service${t}${t}A rule." \
  "kind${t}maybe${t}SKILL.md${t}judge${t}service${t}${t}A rule." \
  "file${t}open${t}README.md${t}judge${t}service${t}${t}A rule." \
  "linter${t}open${t}SKILL.md${t}lint:funlen${t}service${t}${t}A rule." \
  "form${t}open${t}SKILL.md${t}grep${t}service${t}${t}A rule." \
  "script${t}open${t}SKILL.md${t}script:${t}service${t}${t}A rule." \
  "task${t}open${t}SKILL.md${t}judge${t}service,web${t}${t}A rule." \
  "twice${t}open${t}SKILL.md${t}judge${t}cli,service,cli${t}${t}A rule." \
  "notask${t}open${t}SKILL.md${t}judge${t}${t}${t}A rule." \
  "count${t}open${t}SKILL.md${t}judge${t}service${t}kept 11/10 service 2026-12-01${t}A rule." \
  "date${t}open${t}SKILL.md${t}judge${t}service${t}asked 2026-12${t}A rule." \
  "reason${t}open${t}SKILL.md${t}judge${t}none${t}out${t}A rule." \
  "judged${t}open${t}SKILL.md${t}judge${t}service${t}out a reason${t}A rule." \
  "empty${t}open${t}SKILL.md${t}judge${t}none${t}${t}" \
  '' >"$tmp/rules.txt"
want='9: has 6 fields, not 7
10: the id Bad_Id is not lowercase words joined by hyphens
11: the id first is the id of line 1 too
12: the kind maybe is not choice, practice or open
13: the file README.md is not a file of the skill
14: the check lint:funlen names no linter or formatter that golangci.yml enables
15: the check grep is not judge, script:<name> or lint:<name>
16: the check script: is not judge, script:<name> or lint:<name>
17: the tasks service,web are not a list of service, client, cli, library and release
18: the tasks cli,service,cli name cli twice
19: the tasks are empty
20: the result kept 11/10 service 2026-12-01 is not empty, text, lint, kept <n>/10 <task> <date>, asked <date> or out <reason>
21: the result asked 2026-12 is not empty, text, lint, kept <n>/10 <task> <date>, asked <date> or out <reason>
22: the result out is not empty, text, lint, kept <n>/10 <task> <date>, asked <date> or out <reason>
23: an out line has the tasks service, not none
24: the rule is empty
25: has 0 fields, not 7'
code=0
got=$(shape "$tmp/rules.txt") || code=$?
[ "$code" = 1 ] && [ "$got" = "$want" ] || fail "the shape check exited $code, and does not give one fault for each bad line" "want: $want
got:  $got"

rules=$root/tests/go_conventions_rules.txt
[ -f "$rules" ] || fail 'tests/go_conventions_rules.txt does not exist' 'It holds the candidate rules of the conventions document, one rule a line.'
faults=$(shape "$rules") || fail 'tests/go_conventions_rules.txt has lines of a wrong shape' "$faults"

echo 'go_conventions_checks_test: ok'
