#!/usr/bin/env bash
# Sends the citations job of skills/github/citations.md to two recorded cases,
# with the prompt that *Finishing* of skills/github/merge.md gives it, at model
# haiku. A case is a merged pull request of this repository: its merge commit is
# the tree, the `Decision` lines come from its description, and
# tests/fixtures/github/scout-<case>.json holds open issues with the title and
# the body that they had at the merge. map-citations.sh adds its section to the
# scout's file, as *Finishing* does.
#
#   217  Three issues, with their comments. #217 added a section to rules.md:
#        its description says 9,931 of the 10,000 characters, and the check of
#        tests/rules_test.sh counts 9,924 at its merge, as *Finishing* counts
#        again.
#        - #117 says that rules.md "has 337 left, so the second option below
#          fits too". It cites no line of rules.md, and nobody corrected it
#          after the merge.
#        - #205's title says that "rules.md has 337 characters left under the
#          cap". A comment says it too, with backticks around rules.md.
#        - No decision makes a sentence of #179 false.
#   715  40 of the 57 issues that were open, without their comments: each one
#        that names a changed file, and those with the most citations of the
#        rest. Their bodies have the size at which collect.sh stops. They hold
#        about 430 citations, and the merge moved three lines of them (#701).
#        - #657, #659, #660, #661 and #662 tell the reader to update
#          tests/text_size.txt, which #715 deleted. Each was corrected by hand
#          after the merge. map-citations.sh prints these lines for the agent
#          that sends the scout, so one that the report misses is no failure
#          when the script gives it: the eval names it on a line of its own
#          (#724).
#        - #340 and #462 cite lines of docs/ARCHITECTURE.md that moved by one.
#
# It prints each report, and exits 1 when a report misses a false sentence
# above that the script does not give, or a citation that the section gives as
# holds or moved, gives a false sentence of #179, says that it left a part
# unchecked, or gives a citation that the section does not list. The section is
# the list of what the scout checks.
#
# It calls the model, so it costs tokens and is not part of `make check`: run
# it by hand after a change to skills/github/citations.md or to *Finishing*.
# It runs with this machine's other plugins and settings, but no MCP server
# and no Codex login (#526), and needs the history of this checkout down to
# #217. --craft takes the skill from another folder, as a copy of the base.
# --check judges the reports of an earlier run again, with no model. On
# 2026-12-31, a run of 715 cost $0.13, and $1.01 on the text before #701, where
# the scout checked each citation. A run of 217 cost $0.01.
#
# Usage: tests/github_scout_eval.sh [--craft <folder>] [runs, default 3] [217|715]
#        tests/github_scout_eval.sh --check <logs folder>

# shellcheck disable=SC2016 # the backticks are Markdown's
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
usage() { echo "usage: $0 [--craft <folder>] [runs, at least 1] [217|715] | --check <logs folder>" >&2; exit 2; }
craft=$root logs=
if [ "${1:-}" = --check ]; then
  { [ $# = 2 ] && [ -d "$2" ]; } || usage
  logs=$(cd "$2" && pwd)
  shift 2
fi
if [ "${1:-}" = --craft ]; then
  [ -f "${2:-}/skills/github/citations.md" ] || usage
  craft=$(cd "$2" && pwd)
  shift 2
fi
runs=${1:-3} cases=${2:-217 715}
# A case alone is no number of runs: 715 would start 1,430 paid sessions.
[ "$#" -le 2 ] && [ "$runs" -ge 1 ] 2>/dev/null && [ "$runs" -le 100 ] || usage
case $cases in 217 | 715 | '217 715') ;; *) usage ;; esac

# facts <case>: sets merge, subject and decisions, the lines that *Finishing*
# takes from the description; and false_in, an issue and words of its sentence
# that a decision made false on each line.
facts() {
  case $1 in
    217)
      merge=f8fa244a39aca5f1aeecfb85748b717c4ba6200c
      subject='feat(product): add a skeptic that asks whether a task is worth doing before the work (#217)'
      decisions='Decision 1: Add the product skill: a skeptic that checks whether a task is worth doing before the work, with a Fable and Codex panel and a store of product decisions in docs/PRODUCT.md and docs/pdr/.
Decision 2: The start of a feature in the architecture skill keeps Problem and Touches; whether to build is the product skill'"'"'s report.
Decision 3: review-loop checks the worth before round 1 (Worth first), and a finding that shows a capability gives nothing goes to the person, not to a rebuild.
Decision 4: rules.md gets the section "Worth before work", and now has 9,924 of the 10,000 characters that tests/rules_test.sh allows.
Decision 5: tests/review_loop_eval.sh marks the product skill'"'"'s reader as a prompt of kind P.'
      # The comments say "337 characters left" too: these words are in the body
      # of #117 and the title of #205 only.
      false_in='117 has 337 left
205 rules.md has 337 characters left'
      ;;
    715)
      merge=589f48b9f95f4e141416cb333237d1c99055202e
      subject='refactor(tests): remove the recorded sizes of texts and the empty debt list (#715)'
      decisions='Decision 1: tests/text_size.txt, the record of the exact size of each text, and its test tests/text_size_test.sh are deleted. No text has a recorded size any more, and a change to a text updates no number.
Decision 2: Two limits stay, both set by the host: 20,000 characters for a SKILL.md, and 10,000 for the hook output that holds rules.md. The empty debt list of the first one is gone, so a SKILL.md past the cap fails with no exception.
Decision 3: The loop of tests/rules_test.sh over the words "task'"'"'s module" is now five lines of tests/rules_pins.txt. No pin goes.
Decision 4: ADR 0010 is now "No text has a recorded size or a size budget".
Decision 5: ADR 0009 loses the size budgets, and is cut to its two rules: when a sentence comes into a text, and when it goes out.'
      false_in='657 text_size.txt
659 text_size.txt
660 text_size.txt
661 text_size.txt
662 text_size.txt'
      ;;
  esac
}

# prepare <case>: the tree, <case>.collect.txt, <case>.section with the
# citations, and <case>.named with the lines that name a deleted file.
prepare() {
  local issues=$root/tests/fixtures/github/scout-$1.json tree=$logs/$1.tree
  facts "$1"
  git -C "$root" cat-file -e "$merge^{commit}" 2>/dev/null || { echo "$0: this checkout has no commit $merge (#$1)" >&2; exit 2; }
  # The runs only read the tree, so they share it. It is a repository of its
  # own because the scout reads it with git ls-files and git grep.
  mkdir -p "$tree" "$logs/$1.bin"
  git -C "$root" archive "$merge" | tar -x -C "$tree"
  git -C "$tree" init -q -b main
  git -C "$tree" config user.name eval
  git -C "$tree" config user.email eval@example.com
  git -C "$tree" config commit.gpgsign false
  git -C "$tree" add -A
  git -C "$tree" commit -qm "$subject"
  # The entries, as collect.sh writes them.
  jq -r 'def line: "#\(.number) \(.title) [\([.labels[].name] | join(", "))] open";
    "# collect.sh filing in kalinichenko88/craft-skills", "", "== Open issues", "", (.[] | line), "", "== Bodies", "",
    (.[] | "==> " + line, "status: free", "also: 0", "", .body, "",
      ((.comments // [])[] | "-- comment by \(.author)", "", .body, "")),
    "== end: \(length) entries"' "$issues" >"$logs/$1.collect.txt"
  # map-citations.sh reads the merge and the open issues with gh.
  jq --argjson pr "$1" --arg merge "$merge" '{me: "eval", repo: "kalinichenko88/craft-skills",
    issues: map({number, title, body, state: "OPEN", assignees: [], comments: [], labels: [.labels[].name]}),
    prs: [{number: $pr, state: "MERGED", mergeCommit: {oid: $merge}}]}' "$issues" >"$logs/$1.state.json"
  printf '#!/usr/bin/env bash\nexec bash %q %q "$@"\n' "$root/tests/fake_gh.sh" "$logs/$1.state.json" >"$logs/$1.bin/gh"
  chmod +x "$logs/$1.bin/gh"
  (cd "$root" && PATH="$logs/$1.bin:$PATH" bash "$craft/skills/github/scripts/map-citations.sh" "$logs/$1.collect.txt" "$1") >"$logs/$1.printed"
  sed '/^== end/q' "$logs/$1.printed" >"$logs/$1.section"
  sed '1,/^== end/d' "$logs/$1.printed" >"$logs/$1.named"
}

# The installed copy of the plugin is turned off, so the rules come from
# --craft. run <case> <run>: the report goes to <case>.<run>.txt. Each run gets
# its own copy of the file, because the collector's bodies adds to the file
# that it gets.
run() {
  local id=$1.$2 prompt
  facts "$1"
  cp "$logs/$1.collect.txt" "$logs/$id.collect.txt"
  prompt="Read $craft/skills/github/citations.md and do what it says.
Job: citations.
File: $logs/$id.collect.txt
Collector: bash $craft/skills/github/scripts/collect.sh
Tree: $logs/$1.tree
$decisions"
  mkdir "$logs/$id.codex"
  (cd "$logs/$1.tree" && CODEX_HOME="$logs/$id.codex" claude -p --strict-mcp-config --model haiku --output-format json \
    --settings '{"language":"English","enabledPlugins":{"craft@kalinichenko":false,"kalinichenko@kalinichenko":false}}' \
    --max-budget-usd 2 --plugin-dir "$craft" --dangerously-skip-permissions "$prompt") >"$logs/$id.json" 2>&1 || true
  # The text of a session that ends in an error is no report.
  jq -r 'select(.is_error != true) | .result // empty' "$logs/$id.json" >"$logs/$id.txt" 2>/dev/null || true
}

if [ -z "$logs" ]; then
  logs=$(mktemp -d)
  for c in $cases; do prepare "$c"; done
  for c in $cases; do for i in $(seq "$runs"); do run "$c" "$i" & done; done
  wait
fi

# blocks <case>: the lines of the report, each after the number of the issue
# whose block holds it. A block starts at a line with the number of an issue
# and four words in a row of its title, in any markup: runs wrote "PR-less
# issue #117 …", and the title without its "rules: ".
blocks() {
  jq -r '.[] | "\(.number)\t\(.title)"' "$root/tests/fixtures/github/scout-$1.json" >"$logs/titles"
  awk '
    function plain(s) { gsub(/[^A-Za-z0-9#]+/, " ", s); return " " s " " }
    NR == FNR { n = $1; sub(/^[0-9]+\t/, ""); title[n] = plain($0); next }
    { s = plain($0)
      for (n in title) if (index(s, "#" n " ")) {
        k = split(title[n], w, " ")
        for (i = 1; i + 3 <= k; i++) if (index(s, " " w[i] " " w[i + 1] " " w[i + 2] " " w[i + 3] " ")) cur = n
      }
      print cur "\t" $0 }' "$logs/titles" "$logs/$1.$2.txt"
}
# judge <case> <run>: what the report misses, or nothing.
judge() {
  local n words got
  facts "$1"
  [ -s "$logs/$1.$2.txt" ] || { echo '; no report'; return; }
  got=$(blocks "$1" "$2")
  # A sentence counts as false only with the number of a decision, not with
  # one in the quote.
  falsified() { awk -F'\t' -v n="$1" '$1 == n' <<<"$got" | grep -i false | grep -iE 'decision[[:space:]]+#?[0-9]'; }
  # The lines of an issue in the list of the script have an indent.
  listed() { awk -v n="#$1" '/^#/ { on = $1 == n; next } on' "$logs/$2.named" 2>/dev/null; }
  while read -r n words; do
    falsified "$n" | grep -qF "$words" && continue
    if listed "$n" "$1" | grep -qF "$words"; then echo "$1.$2: the script gives #$n, and the report misses it" >&2
    else printf '; no false sentence of #%s with "%s"' "$n" "$words"; fi
  done <<<"$false_in"
  [ "$1" != 217 ] || ! falsified 179 | grep -q . || printf '; a false sentence of #179'
  # The citations of the report against the ones of the section: each holds and
  # moved to of the section is in the report, and the report gives no other
  # citation. A citation line has a path or a :N, and one of the results.
  awk -F'\t' '
    function cited(s) { # sets path and lines to the first citation of s
      if (!match(s, /:[0-9]+(-[0-9]+)?/)) return 0
      lines = substr(s, RSTART, RLENGTH); path = substr(s, 1, RSTART - 1); sub(/.*[^A-Za-z0-9_.\/-]/, "", path)
      return 1
    }
    function same(a, b) { # one path, or one is the end of the other
      return a == "" || b == "" || a == b || substr(a, length(a) - length(b)) == "/" b || substr(b, length(b) - length(a)) == "/" a
    }
    NR == FNR {
      if (/^#/) { split($0, h, " "); cur = substr(h[1], 2) }
      else if (/ — / && cited($0)) {
        res = $0; sub(/.* — /, "", res)
        if (path == "" && sub(/^[^(]*\(/, "")) { sub(/\) — .*/, ""); path = $0 } # :12 (a.sh)
        listed[cur, lines] = path
        if (res ~ /^(holds|moved to )/) want[cur, lines] = res
      }
      next
    }
    $2 !~ /quote:|false by/ && $2 ~ /(—|–| - ).*(holds|moved|gone|skipped)/ && cited($2) {
      k = $1 SUBSEP lines
      if (!(k in listed) || !same(path, listed[k])) { extra++; next }
      if (!(k in want)) next
      if (want[k] == "holds") { if ($2 ~ /holds/) delete want[k]; next }
      to = $2
      if (!sub(/.*moved to /, "", to) || !cited(to)) next
      p = path; l = lines; cited(want[k])
      if (l == lines && same(p, listed[k])) delete want[k]
    }
    END {
      for (k in want) { split(k, h, SUBSEP); printf "; %s of #%s: no \"%s\"", h[2], h[1], want[k] }
      if (extra) printf "; %d citations that the section does not list", extra
    }' "$logs/$1.section" - <<<"$got"
  # The words of an issue, in a quote or in its title, say nothing of the scout.
  if grep -vE 'quote:|false by|\] open' "$logs/$1.$2.txt" | grep -qiE 'partial|not (yet )?(been )?(checked|verified|finished)|unchecked|did not (check|finish|reach|read|verify)|ran out'; then
    printf '; it left a part unchecked'
  fi
}

failed=0
for c in $cases; do
  [ -e "$logs/$c.1.collect.txt" ] || continue # --check on a run of one case
  for i in $(seq "$(find "$logs" -name "$c.*.collect.txt" | wc -l)"); do
    missed=$(judge "$c" "$i")
    if [ -z "$missed" ]; then verdict=pass; else verdict="FAIL$missed"; failed=1; fi
    echo "== $c.$i: $verdict ($(jq -r '"\(.num_turns) turns, \((.duration_ms // 0) / 1000 | floor) s, $\(.total_cost_usd)"' "$logs/$c.$i.json" 2>/dev/null || echo 'no result'))"
    cat "$logs/$c.$i.txt" 2>/dev/null || true
  done
done
[ -n "${verdict:-}" ] || { echo "$0: $logs holds no report" >&2; exit 2; }
echo "Logs: $logs"
exit "$failed"
