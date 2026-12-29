#!/usr/bin/env bash
# Sourced by tests/go_conventions_eval.sh: the judge of a run or of a sample
# of tests/fixtures/go_conventions. It reads root, fixtures, rules, task, logs
# and start of the eval.
# shellcheck disable=SC2154 # the eval sets root, fixtures, rules, task, logs and start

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

# judge <tree> <out>: the verdicts of the judge on the files of <tree>,
# against the judge lines of the task, judge_batch lines a call (#529). The
# files, and all the judge lines of the task as the context of each batch, go
# into <out>/judge-files.txt, the system prompt of each call: the same text in
# each call, so that a call after the first one reads it from the prompt
# cache. With no context, a batch broke stdlib-first on go-flags, which a
# line of another batch chooses. The verdicts of all calls go into <out>/judge.json as one
# {"verdicts": [...]}, which verdicts reads. A reply with no verdicts list
# stops the calls, and judge.json holds that reply as it is, so that verdicts
# fails on it. The whole output of each call, with its cost and its tokens,
# goes to <out>/judge-call.json, one JSON object after another; its stderr,
# to the terminal. The flags are those of tests/writing_eval.sh.
# ponytail: 40 lines a call, as the judge missed two breaks of the cli
# negative among 172 lines, and found them in a call with those 2 lines
# alone; move it when a sample misses a break.
judge_batch=40
judge() {
  local all n k=0 reply batch
  mkdir -p "$2"
  all=$(lines "$task")
  { echo 'The FILES of a Go module, each after its path, with its lines numbered, and ALL_RULES, each rule'
    echo 'for Go code that the module is judged by, after its id.'; echo; echo '<FILES>'; files "$1"; echo '</FILES>'
    echo; echo '<ALL_RULES>'; printf '%s\n' "$all"; echo '</ALL_RULES>'; } >"$2/judge-files.txt"
  : >"$2/judge-call.json"
  echo '{"verdicts": []}' >"$2/judge.json"
  n=$(grep -c . <<<"$all") || true
  while [ $((k * judge_batch)) -lt "$n" ]; do
    batch=$(sed -n "$((k * judge_batch + 1)),$(((k + 1) * judge_batch))p" <<<"$all")
    k=$((k + 1))
    (cd "$logs" && claude -p --strict-mcp-config --model opus --safe-mode --setting-sources project \
      --tools "" --no-session-persistence --output-format json --system-prompt-file "$2/judge-files.txt" \
      <<<"$(judge_prompt "$batch")") >"$2/call.json" || true
    cat "$2/call.json" >>"$2/judge-call.json"
    reply=$(jq -r '.result // empty' "$2/call.json" 2>/dev/null) || true
    # the reply from its first {, as verdicts reads it
    if batch=$(awk 'f || /\{/ { if (!f) sub(/^[^{]*/, ""); f = 1; print }' <<<"$reply" |
      jq -nce 'input | .verdicts | if type == "array" then . else error("no list") end' 2>/dev/null); then
      jq -c --argjson add "$batch" '.verdicts += $add' "$2/judge.json" >"$2/call.json" && mv "$2/call.json" "$2/judge.json"
    else
      printf '%s\n' "$reply" >"$2/judge.json"
      break
    fi
  done
  rm -f "$2/call.json"
}

# judge_prompt <lines>: the prompt of one call of the judge, with <lines>, the
# judge lines of its batch, as lines prints them.
judge_prompt() {
  printf '%s\n' "Below are the RULES for Go code, each after its id. The system prompt holds the FILES of a Go
module, each after its path, with its lines numbered, and ALL_RULES. For each rule, decide whether
the files keep it. Judge each rule beside all of ALL_RULES: a module, a folder or a pattern that one
of them asks for breaks no other rule. A rule that the files give no occasion to break is kept. A
rule that asks for a thing, as an interface for a dependency, a middleware of a service or a file as
a README or a LICENSE, is broken where the module does without it, as with a direct call of the
dependency or with no such file. Give \"kept\": false only with the path and the number of a line
that breaks the rule, as \"at\": for a missing thing, the line that does without it, and for a
missing file, its path with the line 0. Answer with the one JSON object alone, with no text around
it, and with a verdict for each id of the RULES:
{\"verdicts\": [{\"id\": \"<id>\", \"kept\": true}, {\"id\": \"<id>\", \"kept\": false, \"at\": \"<path>:<line>\"}]}

<RULES>
$1
</RULES>"
}

# build <sample> <folder>: the whole tree of <sample> in <folder>, a new
# folder. A sample in judge/ holds only the files that differ from
# reference/. A sample of cli or of library is a module of its own, with the
# Makefile of reference/. Each other one is a copy of reference/ with the
# files of the sample over it; service-negative has no mock of the clock. The
# config of golangci-lint is the one of the skill, with the module path of the
# sample, and a cli or library sample has no go.sum, which files leaves out.
build() {
  case ${1##*/} in
    cli-* | library-*) mkdir "$2" && cp "$fixtures/reference/Makefile" "$2" ;;
    service-negative) cp -R "$fixtures/reference" "$2" && rm -r "$2/internal/sqlite/mocks" ;;
    *) cp -R "$fixtures/reference" "$2" ;;
  esac && cp -R "$1/." "$2" &&
    sed "s|example\.com/module|$(sed -n 's/^module //p' "$2/go.mod")|" "$root/skills/go-conventions/golangci.yml" >"$2/.golangci.yml"
}

# sample <name> <sample> <kept> <ids>: the judge on a sample, built in
# <logs>/<name>/, its reply in <logs>/<name>.out/. It removes the tree after
# the judge, as a session of the task runs in the folder beside it. Prints how
# many ids of the list <ids> get the verdict kept <kept>, then each id that
# does not, with its verdict. Exits 1 when an id does not, or the reply holds no verdicts list,
# and 2, before the call, when the sample or its ids are missing, or the
# sample does not build.
sample() {
  local found
  [ -d "$2" ] && [ -n "$4" ] || { echo "$0: no $1 sample $2, or no id for it" >&2; exit 2; }
  build "$2" "$logs/$1" || { echo "$0: the $1 sample $2 does not build" >&2; exit 2; }
  judge "$logs/$1" "$logs/$1.out"
  rm -rf "${logs:?}/$1"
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
