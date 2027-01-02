#!/usr/bin/env bash
# Reads the text of a skill against the scenario file of its flow, for #243 and
# #294: an edit of a skill's text that drops a branch of a flow fails no other
# test. Only a paid run of a flow, as tests/flows_eval.sh, which /release or a
# person starts, can show it. Each file in scenarios/*/*.md has a row in
# `rows` below: the scenario file, then the files of the skill that its flow
# reads. The eval runs each row, or the row of the scenario file that its
# first argument names, or with --changed each row with a file that differs
# between the base and the working tree, also an untracked one. The rows run
# side by side, five at a time. CI runs the eval with --changed on each pull
# request (ADR 0007). A scenario file with no row stops the eval before a run,
# and so does a file of a row that is missing in the working tree.
#
# Each run is one haiku session of `claude -p` with no tool. It gets the
# scenario file, its Then and Never items with an id, and the files of the
# row, each line with its path and number. For each item it answers with the
# line that produces it, or none. The eval makes k runs on the text at a base
# commit and k on the working tree, both with the scenario file of the working
# tree. An item is LOST when most runs on the working tree give no line for
# it, as none or by leaving it out, at most a fifth of the runs on the base
# do, and a line that the base gives it is near a change of the row's files:
# in a paragraph that the change touches, or in a file that a changed line
# names, as a pointer to it. The LOST line names that line of the base. An
# item that the base gives no line in more runs is too weak to judge, as a
# weak Never item that no line produces. A row with a LOST item gets a second
# set of k runs on each side, in again/ of its runs folder, and an item stays
# LOST only when the second set loses it too. On PR #391, both sets lost 5
# items whose lines no change came near (#393); on PR #438, a dropped pointer
# to filing.md lost 2, and they stay LOST.
#
# An item is NO LINE when most runs on the working tree give no line for it,
# and it is not LOST: a sign that no file of its row gives it (#666). When no
# skill file of the row differs, both sides have the same prompt, so the
# working tree alone gets its k runs: they show an item that a change of the
# scenario file adds and no file of the row gives.
#
# The rule before #328, one set with half of the runs on the base, failed 3 of
# 8 runs of the CI job on pull requests, on items at 3 of 5 against 1 or 2 of 5
# on the base that the next run did not give again. Measured on 2026-11-11
# with k = 5, on texts equal to the base, 3 rows of filing.md and 2 of
# worth.md: that rule lost an item in 2 rows, the second set alone or the
# fifth alone in 1, and both in none. On a cut of lines 32 to 35 and 45 of
# take-in.md, this rule loses 13 of the 17 items that the cut lines produce,
# 16 in the first set, each with a line in all runs on the base.
#
# Measured before #328 on two cuts of five lines of take-in.md with k = 5: 22
# of the 26 items that the cut lines produce are LOST, and no other item. One
# run on each text finds 107 of 130, with 11 other items over 10 pairs. With no
# rule against a general step in the prompt, 2 of 16: Haiku gives the nearest
# heading or the rule for errors. A new row counts after the same measure: one
# cut of 3 to 5 lines that its scenarios need, 5 runs on the cut text against
# 5 on the base, with the result in the pull request that adds the row.
#
# Each run costs about $0.02, so the eval is not part of `make check`. A LOST
# item is a result, not an error: it exits 0. So is a NO LINE item, and it
# fails no job of CI: some stay so by a decision (#359, #367). The runs folder
# keeps the items, the prompts, near.txt and the answers. With --check, it runs
# only the checks, on the folder of an earlier run. `make check` runs them so
# on tests/fixtures/scenarios_text, through
# tests/scenarios_text_checks_test.sh.
#
# Usage: tests/scenarios_text_eval.sh [scenario file | --changed] [runs, default 5] [base, default the merge base with origin/main]
#        tests/scenarios_text_eval.sh --check <runs folder>

# shellcheck disable=SC2016 # Markdown's backticks
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
# A row names a script too when its header and its output hold a rule of the
# flow, as the ways to go on where worktree.sh stops (#658, #659).
rows=(
  'scenarios/github/take-in.md skills/github/SKILL.md skills/github/take-in.md skills/github/duplicates.md skills/github/neighbours.md skills/github/continue.md skills/github/tracker.md skills/github/scout.md skills/github/citations.md skills/github/scripts/take-in-check.sh skills/github/scripts/worktree.sh'
  'scenarios/github/start.md rules.md skills/github/SKILL.md skills/github/start.md'
  'scenarios/github/filing.md rules.md skills/github/SKILL.md skills/github/filing.md skills/github/tracker.md skills/github/scout.md skills/github/plugin-defect.md skills/github/public.md'
  'scenarios/github/pull-request.md rules.md skills/github/SKILL.md skills/github/merge.md skills/review-loop/SKILL.md skills/review-loop/summary.md skills/github/filing.md skills/github/take-in.md skills/github/duplicates.md skills/github/neighbours.md skills/github/tracker.md skills/github/citations.md skills/github/scripts/closes.sh skills/github/scripts/merge.sh skills/github/scripts/checks.sh skills/github/session-scout.md skills/github/plugin-defect.md'
  'scenarios/review-loop/review.md skills/review-loop/SKILL.md skills/review-loop/readers.md skills/review-loop/documents.md skills/review-loop/walk.md skills/review-loop/codex.md skills/review-loop/summary.md skills/product/spec.md skills/github/SKILL.md skills/github/public.md skills/github/merge.md skills/github/filing.md'
  'scenarios/architecture/decision.md rules.md skills/architecture/SKILL.md skills/architecture/first-file.md skills/architecture/invariants.md skills/architecture/adrs.md skills/product/spec.md'
  'scenarios/product/worth.md rules.md skills/product/SKILL.md skills/product/reader.md skills/product/store.md skills/review-loop/SKILL.md skills/review-loop/summary.md skills/github/take-in.md skills/roadmap/SKILL.md'
  'scenarios/product/build.md rules.md skills/product/SKILL.md skills/product/spec.md skills/product/build.md skills/architecture/SKILL.md skills/github/SKILL.md skills/github/take-in.md skills/github/continue.md skills/bug-fix/SKILL.md skills/review-loop/SKILL.md skills/review-loop/summary.md'
  'scenarios/readme/front.md skills/readme/SKILL.md'
  'scenarios/roadmap/next.md skills/roadmap/SKILL.md skills/roadmap/lanes.md skills/roadmap/planning.md'
  'scenarios/roadmap/milestone.md skills/roadmap/SKILL.md'
  'scenarios/roadmap/later.md skills/roadmap/SKILL.md'
  'scenarios/roadmap/plan.md skills/roadmap/SKILL.md skills/roadmap/planning.md skills/github/filing.md'
  'scenarios/roadmap/triage.md skills/roadmap/SKILL.md skills/roadmap/triage.md skills/github/take-in.md skills/github/duplicates.md skills/github/filing.md skills/github/tracker.md'
)
usage() { echo "usage: $0 [scenario file | --changed] [runs] [base] | --check <runs folder>" >&2; exit 2; }
# row_of <scenario file>: the row of that file, or a status of 1.
row_of() {
  local r
  for r in "${rows[@]}"; do [ "${r%% *}" != "$1" ] || { echo "$r"; return 0; }; done
  return 1
}

# check <runs folder>: a LOST line for each item that most runs on the working
# tree give no line for, at most a fifth of the runs on the base, and a run on
# the base gives a line of near.txt in the folder, the first of which the LOST
# line names. When the folder holds a second set of runs in again/, an item is
# LOST only when each set loses it, and the line gives the counts of both sets
# together. A NO LINE line for each other item that most runs on the working
# tree give no line for, in both sets together. An item that a run answers
# none, or leaves out, has no line in that run. A run with no answer counts on
# neither side. With no base*.txt, the working tree alone had its runs.
check() {
  local f=(s=1 "$1"/change*.txt) old=("$1"/base*.txt) sets=1 based=
  [ ! -e "${old[0]}" ] || { f+=("${old[@]}"); based=1; }
  [ ! -d "$1/again" ] || { f+=(s=2 "$1"/again/base*.txt "$1"/again/change*.txt); sets=2; }
  awk -v sets="$sets" -v based="$based" 'FILENAME ~ /near\.txt$/ { near[$0]; next }
    FILENAME ~ /items\.tsv$/ { split($0, a, "\t"); order[++n] = a[1]; name[a[1]] = a[2] ": " a[3]; next }
    { split($0, w, " ") }
    !(w[1] in name) { next }
    !(FILENAME in answered) { answered[FILENAME]; side = FILENAME; sub(/.*\//, "", side); sub(/[0-9]+\.txt$/, "", side); runs[s, side]++ }
    w[2] != "none" { cited[s, side, w[1]]++ }
    side == "base" && !(w[1] in at) && match(w[2], /^[^:]+:[0-9]+/) {
      l = substr(w[2], 1, RLENGTH); p = l; sub(/:[0-9]+$/, "", p)
      if (l in near || (p ":*") in near) at[w[1]] = l
    }
    END {
      for (s = 1; s <= sets; s++) {
        if (!runs[s, "change"] || (based && !runs[s, "base"])) { print "no answer on the working tree or on the base" > "/dev/stderr"; exit 2 }
        rc += runs[s, "change"]
        rb += runs[s, "base"]
      }
      for (i = 1; i <= n; i++) {
        id = order[i]
        c = b = 0
        all = 1
        for (s = 1; s <= sets; s++) {
          cs = runs[s, "change"] - cited[s, "change", id]
          bs = runs[s, "base"] - cited[s, "base", id]
          if (2 * cs <= runs[s, "change"] || 5 * bs > runs[s, "base"]) all = 0
          c += cs
          b += bs
        }
        if (all && id in at) {
          lost++
          printf "LOST %s %s (no line in %d of %d runs, on the base in %d of %d; base line %s, near a change)\n", id, name[id], c, rc, b, rb, at[id]
        } else if (2 * c > rc) {
          printf "NO LINE %s %s (in %d of %d runs%s)\n", id, name[id], c, rc, based ? sprintf(", on the base in %d of %d", b, rb) : ""
        }
      }
      printf "%d of %d items lost, %d runs on the working tree and %d on the base\n", lost, n, rc, rb
    }' "$1/near.txt" "$1/items.tsv" "${f[@]}"
}

if [ "${1:-}" = --check ]; then
  [ "$#" = 2 ] || usage
  check "$2"
  exit 0
fi
selected=("${rows[@]}")
changed=
case "${1:-}" in
*.md)
  row=$(row_of "${1#./}") || { echo "$0: $1 has no row" >&2; exit 2; }
  selected=("$row")
  shift
  ;;
--changed)
  changed=1
  shift
  ;;
esac
[ "$#" -le 2 ] || usage
runs=${1:-5}
[ "$runs" -ge 1 ] 2>/dev/null || usage
base=${2:-$(git -C "$root" merge-base origin/main HEAD)}
git -C "$root" rev-parse -q --verify "$base^{commit}" >/dev/null || { echo "$0: no commit $base" >&2; exit 2; }
for f in "$root"/scenarios/*/*.md; do
  f=${f#"$root/"}
  row_of "$f" >/dev/null || { echo "$0: $f has no row: add one, measured as the header says" >&2; exit 2; }
done
if [ -n "$changed" ]; then
  selected=()
  for row in "${rows[@]}"; do
    read -r -a files <<<"$row"
    if ! git -C "$root" diff --quiet "$base" -- "${files[@]}" ||
      [ -n "$(git -C "$root" ls-files --others --exclude-standard -- "${files[@]}")" ]; then
      selected+=("$row")
    fi
  done
  [ "${#selected[@]}" -gt 0 ] || { echo "No file of a row differs from $base."; exit 0; }
  echo "Changed rows: ${selected[*]%% *}"
fi

# items: each Then and Never item of $scenario: <scenario number>.<T or N><item
# number>, the scenario, and the item's text with its continuation lines.
items() {
  awk 'function flush() { if (id != "") printf "%s\t%s\t%s\n", id, s, t; id = "" }
    /^## / { flush(); n++; s = substr($0, 4); sec = ""; next }
    /^Then:/ { flush(); sec = "T"; k = 0; next }
    /^Never:/ { flush(); sec = "N"; k = 0; next }
    /^(Given|When):/ { flush(); sec = ""; next }
    sec != "" && /^- / { flush(); id = n "." sec (++k); t = substr($0, 3); next }
    id != "" && /^  / { sub(/^ +/, ""); t = t " " $0; next }
    { flush() }
    END { flush() }' "$root/$scenario"
}

# was <file>: its path on the base, another one when the change renames it.
was() {
  git -C "$root" diff -M --diff-filter=R --name-status "$base" |
    awk -F'\t' -v f="$1" '$3 == f { old = $2 } END { print (old == "" ? f : old) }'
}
# lines <side>: the skill's files on that side, each line with its path and
# number. A file that the base does not have, as a new one, gives the base no
# line.
lines() {
  local f
  for f in "${files[@]}"; do
    if [ "$1" = base ]; then git -C "$root" show "$base:$(was "$f")" 2>/dev/null; else cat "$root/$f"; fi |
      awk -v f="$f" '{ print f ":" FNR ": " $0 }'
  done
}
# near: the lines of the base near a change of the row's files, for check:
# <path>:<line> for each line of a paragraph that the change touches, and
# <path>:* for each file of the row that a changed line names, as a pointer
# to it. A blank line ends a paragraph, and a list item or a table row starts
# one. An insertion touches the lines on each side of it.
near() {
  local f old=()
  for f in "${files[@]}"; do old+=("$(was "$f")"); done
  { git -C "$root" diff -M -U0 --no-prefix --no-color --no-ext-diff "$base" -- "${files[@]}" "${old[@]}"; echo '=== base'; lines base; } |
    awk -v files="${files[*]}" 'function flush(k) { if (touched) for (k = 1; k <= m; k++) print para[k]; m = touched = 0 }
      BEGIN { split(files, fs, " "); for (i in fs) { b = fs[i]; sub(/.*\//, "", b); file[fs[i]] = b } }
      !text && /^=== base$/ { text = 1; next }
      !text && /^(---|\+\+\+) / { cur = substr($0, 5); next }
      !text && /^@@ / { split(substr($2, 2), r, ","); n = r[2] == "" ? 1 : r[2] == 0 ? 2 : r[2]; for (k = r[1]; k < r[1] + n; k++) hit[cur, k]; next }
      !text { if (/^[-+]/) for (g in file) if (index($0, file[g])) named[g]; next }
      { match($0, /:[0-9]+: /); f = substr($0, 1, RSTART - 1); l = substr($0, RSTART + 1, RLENGTH - 3) + 0; t = substr($0, RSTART + RLENGTH) }
      f != pf || t ~ /^[ \t]*$/ || t ~ /^ *([-*+] |[0-9]+\. |\|)/ { flush(); pf = f }
      t !~ /^[ \t]*$/ { para[++m] = f ":" l; if ((f, l) in hit) touched = 1 }
      END { flush(); for (g in named) print g ":*" }'
}
prompt() {
  cat <<'EOF'
You check the text of a skill against the scenarios of its flow. The scenario
file says what the flow does, as seen from outside. The skill's files are the
text that an agent follows to run the flow; each of their lines starts with
its path and line number.

For each Then and Never item in the list, find the line of the skill's files
that produces it in the state of its scenario's Given:
- for a Then item, the line that makes the run reach that outcome;
- for a Never item, the line that keeps the run from doing it: a stop or a
  wait before it, or a rule against it.
The line must name the state of the Given, or the outcome itself. A line about
another case does not count, nor a line that names only a general step: a
heading, a rule for errors, or "act on what was printed". When no line
produces the item in that state, the answer is none.

Answer with one line per item, in the order of the list, and nothing else:
`<id> <path>:<line> "<the words of that line that name it>"` or `<id> none`.

=== The scenario file
EOF
  cat "$root/$scenario"
  printf '\n=== The items: <id> | <scenario> | <item>\n'
  awk -F'\t' '{ print $1 " | " $2 " | " $3 }' "$logs/items.tsv"
  printf "\n=== The skill's files\n"
  lines "$1"
}
# run <folder> <side> <i>: one session in an empty folder, so that no file of a
# project reaches it; its answer goes to <side><i>.txt in <folder>. The text of
# a session that ends in an error is no answer.
run() {
  local dir
  dir=$(mktemp -d)
  (cd "$dir" && claude -p --strict-mcp-config --model haiku --tools '' --setting-sources project \
    --settings '{"language":"English"}' --no-session-persistence \
    --output-format json --max-budget-usd 1 <"$logs/$2.prompt") >"$1/$2$3.json" 2>&1 || true
  jq -r 'select(.is_error != true) | .result // empty' "$1/$2$3.json" >"$1/$2$3.txt" 2>/dev/null || true
  rm -rf "$dir"
}
# run_set <folder>: $runs runs on each side, all at once, into <folder>, and
# none on the base when both sides have the same prompt.
run_set() {
  local j
  for j in $(seq "$runs"); do
    cmp -s "$logs/base.prompt" "$logs/change.prompt" || run "$1" base "$j" &
    run "$1" change "$j" &
  done
  wait
}

# The files of every row are checked first, so that a fault in any row stops
# the eval before a run. A row gets its runs folder only when its runs start.
for row in "${selected[@]}"; do
  read -r -a files <<<"$row"
  for f in "${files[@]}"; do
    [ -f "$root/$f" ] || { echo "$0: $f is not in the working tree: the row of ${files[0]} needs a change" >&2; exit 2; }
  done
done
# eval_row <row>: the runs of one row and its report.
eval_row() {
  read -r -a files <<<"$1"
  scenario=${files[0]}
  files=("${files[@]:1}")
  logs=$(mktemp -d)
  items >"$logs/items.tsv"
  for side in base change; do prompt "$side" >"$logs/$side.prompt"; done
  near >"$logs/near.txt"
  run_set "$logs"
  echo "Scenario: $scenario"
  echo "Runs: $logs"
  # A LOST item can be noise of the model (#328): a row with one gets a second
  # set of runs, and the check keeps only the items that both sets lose.
  last=$logs
  if first=$(check "$logs" 2>/dev/null) && grep -q '^LOST' <<<"$first"; then
    echo "The first set loses $(grep -c '^LOST' <<<"$first") items, so a second set of $runs runs on each side checks them:"
    sed -n 's/^LOST /  /p' <<<"$first"
    last=$logs/again
    mkdir "$last"
    run_set "$last"
  fi
  # With no answer, the first run of the last set tells why, as a token that
  # expired: the CLI puts the reason in .result.
  check "$logs" || { echo "$0: the first run printed: $(jq -r '.result // empty' "$last/change1.json" 2>/dev/null || head -c 300 "$last/change1.json")" >&2; exit 2; }
}
# The rows run side by side, five at a time (#392): a row takes 3 to 7
# minutes, and five rows, 50 runs at once, gave each run its answer on one
# subscription. Each row's report comes in the order of the rows, and a row
# with no answer stops the eval after its group.
# ponytail: a group waits for its slowest row; a pool, if a group gets slow.
# A stop of the eval leaves the runs of its rows going, and they spend tokens
# (#394).
outs=$(mktemp -d)
trap 'rm -rf "$outs"' EXIT
pids=() status=0
# group: waits for each row of the group and prints its report.
group() {
  local k
  [ "${#pids[@]}" -gt 0 ] || return 0
  for k in "${!pids[@]}"; do
    wait "${pids[$k]}" || status=$?
    cat "$outs/$k.out"
    cat "$outs/$k.err" >&2
  done
  pids=()
  [ "$status" = 0 ] || exit "$status"
}
for row in "${selected[@]}"; do
  eval_row "$row" >"$outs/${#pids[@]}.out" 2>"$outs/${#pids[@]}.err" &
  pids+=("$!")
  [ "${#pids[@]}" -lt 5 ] || group
done
group
