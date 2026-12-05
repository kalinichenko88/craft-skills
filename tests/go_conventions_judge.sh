#!/usr/bin/env bash
# Sourced by tests/go_conventions_eval.sh: the judge of a run or of a sample
# of tests/fixtures/go_conventions. It reads rules, task, logs and start of
# the eval.
# shellcheck disable=SC2154 # rules, task, logs and start are set by the eval

# lines <task>: the judge lines of the inventory whose tasks name <task>, as
# "<id>: <rule>".
lines() { awk -F '\t' -v task="$1" '!/^#/ && $4 == "judge" && index("," $5 ",", "," task ",") { print $1 ": " $7 }' "$rules"; }

# files <tree>: each text file of <tree> but go.sum, outside vendor/ and
# .git/, sorted by path, as "== <path>" and its lines, each after its number.
# A file with a NUL byte, as a binary or a database, is left out, and so is an
# empty file, and a file that is the same in <start>, the folder that a run
# of the task starts from.
files() {
  local f
  (cd "$1" && find . \( -name vendor -o -name .git \) -prune -o -type f ! -name go.sum -print) | LC_ALL=C sort |
    while IFS= read -r f; do
      LC_ALL=C grep -Iq . "$1/$f" || continue
      [ -z "${start:-}" ] || ! cmp -s "$1/$f" "$start/$f" || continue
      echo "== ${f#./}"
      awk '{ printf "%6d\t%s\n", FNR, $0 }' "$1/$f"
    done
}

# judge <tree> <out>: the reply of the judge on the files of <tree>, against
# the judge lines of the task, saved as it is in <out>/judge.json; verdicts
# reads it from its first {. The whole output of the call, with its cost and
# its tokens, goes to <out>/judge-call.json; its stderr, to the terminal. The
# call is the one of tests/writing_eval.sh.
judge() {
  local prompt
  prompt="Below are the RULES for Go code, each after its id, and the FILES of a Go
module, each after its path, with its lines numbered. For each rule, decide
whether the files keep it. A rule that the files give no occasion to break is
kept. Give \"kept\": false only with the path and the number of a line that
breaks the rule, as \"at\". Answer with the one JSON object alone, with no
text around it, and with a verdict for each id of the RULES:
{\"verdicts\": [{\"id\": \"<id>\", \"kept\": true}, {\"id\": \"<id>\", \"kept\": false, \"at\": \"<path>:<line>\"}]}

<RULES>
$(lines "$task")
</RULES>

<FILES>
$(files "$1")
</FILES>"
  mkdir -p "$2"
  (cd "$logs" && claude -p --strict-mcp-config --model opus --safe-mode --setting-sources project \
    --tools "" --no-session-persistence --output-format json <<<"$prompt") >"$2/judge-call.json" || true
  jq -r '.result // empty' "$2/judge-call.json" >"$2/judge.json" 2>/dev/null || true
}

# sample <name> <tree> <kept> <ids>: the judge on a sample, its reply in
# <logs>/<name>.out/. Prints how many ids of the list <ids> get the verdict
# kept <kept>, then each id that does not, with its verdict. Exits 1 when an
# id does not, or the reply holds no verdicts list, and 2, before the call,
# when the sample or its ids are missing.
sample() {
  local found
  [ -d "$2" ] && [ -n "$4" ] || { echo "$0: no $1 sample $2, or no id for it" >&2; exit 2; }
  judge "$2" "$logs/$1.out"
  found=$(verdicts "$logs/$1.out") || { echo "== judge on the $1 sample: judge.json holds no verdicts list"; return 1; }
  IDS=$4 awk -v name="$1" -v want="$3" '{ got[$1] = $2 }
    END {
      n = split(ENVIRON["IDS"], id, "\n")
      for (i = 1; i <= n; i++) if (id[i] != "") {
        all++
        v = (id[i] in got) ? got[id[i]] : "no verdict"
        if (v == want) ok++; else miss = miss "   " id[i] ": " v "\n"
      }
      printf "== judge on the %s sample: %d of %d lines %s\n%s", name, ok, all, (want == "true" ? "kept" : "broken"), miss
      exit (ok < all)
    }' <<<"$found"
}
