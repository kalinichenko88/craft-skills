#!/usr/bin/env bash
# Sourced by tests/go_conventions_eval.sh: the reads of the log of a run, its
# stream-json with its stderr lines. Each read takes only the JSON lines.
# shellcheck disable=SC2016 # the $ of jq programs in single quotes

# ended <log>: why the session gives no result, or nothing when it ended well:
# it wrote no result line, or one with is_error, whose text or subtype this
# prints.
ended() {
  jq -nRr '[inputs | fromjson? | select(.type == "result")] | last
    | if . == null then "the session wrote no result line"
      elif .is_error then "the session ended in an error: \(.result // .subtype | tostring | split("\n")[0])"
      else empty end' "$1"
}

# loaded <log>: yes when a Skill call of craft:go-conventions or
# go-conventions comes before the first write of a .go file, by any agent of
# the log, else no. A write is a Write or an Edit of a .go path, or a Bash
# call that writes one with > or tee, found as tests/skill_load_eval.sh finds
# a TypeScript one. With the Skill call and no write, it is yes.
loaded() {
  jq -nRr 'inputs | fromjson? | select(.type == "assistant") | .message.content[]? | select(.type == "tool_use")
    | if .name == "Skill" then (if .input.skill | IN("craft:go-conventions", "go-conventions") then "skill" else empty end)
      elif .name == "Write" or .name == "Edit" then (if .input.file_path // "" | endswith(".go") then "write" else empty end)
      elif .name == "Bash" and (.input.command // "" | test("(>|\\btee( -a)?) *[^ ;&|<>]*\\.go\\b")) then "write"
      else empty end' "$1" | awk '{ print ($0 == "skill" ? "yes" : "no"); done = 1; exit } END { if (!done) print "no" }'
}

# cost <log>: the cost, the time and the tokens of the result line; cache
# counts the tokens that the session wrote to the cache and read from it.
cost() {
  jq -nRr '[inputs | fromjson? | select(.type == "result")] | last
    | if . == null then "no result line" else "$\(.total_cost_usd), \((.duration_ms // 0) / 1000 | floor) s,"
      + " tokens \(.usage.input_tokens // 0) in, \(.usage.output_tokens // 0) out,"
      + " \((.usage.cache_creation_input_tokens // 0) + (.usage.cache_read_input_tokens // 0)) cache" end' "$1"
}

# reads <log> <tree>: for program.md, tests.md, http.md, storage.md,
# concurrency.md, library.md and release.md, yes when the session read the side file
# before its first write of a file of its moment, no when it did not, and -
# with no such write. The moment of a .go file, by the file as it is in
# <tree> at the end of the run: one with a func main(), a _test.go file, one
# that imports net/http, one that imports database/sql, sqlx or a SQL driver,
# and one with a go statement, a chan, or an import of context, net/http,
# sync, errgroup or os/exec, as the row of SKILL.md names. The moment of
# library.md is the first write of any .go file, in a tree with no func
# main() outside testdata/ and a folder whose name starts with _, as
# _example/, which the go tool leaves out. The moment of release.md is the
# first write of a Makefile, a Dockerfile, a .goreleaser.yml or .yaml or a file
# in .github/workflows/, by a Write, an Edit or a Bash > or tee, or a Bash git
# tag that names a tag, as git tag -a v0.1.0. A read is a Read of the file in
# go-conventions/, or a Bash call that names the file, also through a
# variable, as cat $D/program.md; a write is as in loaded, and in a Bash call
# with sed -i, perl -i or python each .go file that it names. A path that is
# not in <tree> from its root, as one from the folder of a cd, names the one
# .go file of <tree> whose path ends with it, with no ./ or ../ in front.
reads() {
  jq -nRr --arg release '(^|/)(Makefile|Dockerfile|\.goreleaser\.ya?ml)$|(^|/)\.github/workflows/' 'inputs | fromjson? | select(.type == "assistant") | .message.content[]? | select(.type == "tool_use")
    | if .name == "Read" then (.input.file_path // "" | capture("go-conventions/(?<f>program|tests|http|storage|concurrency|library|release)\\.md$")? | "read \(.f)")
      elif .name == "Write" or .name == "Edit" then (.input.file_path // "" | (select(endswith(".go")) | "write \(.)"),
        (select(test($release)) | "release"))
      elif .name == "Bash" then (.input.command // "" | (scan("(?:^|[^[:alnum:]_.-])(program|tests|http|storage|concurrency|library|release)\\.md") | "read \(.[0])"),
        (select(any(scan("(?:>|\\btee(?: -a)?) *([^ ;&|<>]+)"); .[0] | test($release)) or test("\\bgit tag +(-[afs] +)*v?[0-9]")) | "release"),
        (if test("\\bsed -i|\\bperl -[a-z]*i|\\bpython") then scan("([^ ;&|<>\\x27\"=(,]+\\.go)\\b")
         else scan("(?:>|\\btee(?: -a)?) *([^ ;&|<>]*\\.go)\\b") end | "write \(.[0])"))
      else empty end' "$1" | GO_FILES=$(cd "$2" 2>/dev/null && find . -name '*.go' | sed 's|^\./||') awk -v tree="$2" '
    BEGIN {
      n = split(ENVIRON["GO_FILES"], list, "\n")
      for (k = 1; k <= n; k++) {
        if (list[k] == "") continue
        have[list[k]] = 1
        if (list[k] ~ /(^|\/)(_[^\/]*|testdata)\//) continue
        while ((getline line < (tree "/" list[k])) > 0) if (line ~ /^func main\(\)/) program = 1
        close(tree "/" list[k])
      }
    }
    function locate(p,   k, hit, c) {
      sub(/^(\.\.?\/)+/, "", p)
      if (p in have) return p
      for (k in have) if (substr(k, length(k) - length(p)) == "/" p) { hit = k; c++ }
      return c == 1 ? hit : p
    }
    function moment(m) { if (!(m in first)) first[m] = (m in read) ? "yes" : "no" }
    function of(m) { return (m in first) ? first[m] : "-" }
    $1 == "read" { read[$2] = 1; next }
    $1 == "release" { moment("release"); next }
    $1 == "write" {
      p = substr($0, 7); name = tree; sub(/.*\//, "", name)
      i = index(p, "/" name "/"); if (i) p = substr(p, i + length(name) + 2)
      p = locate(p); f = tree "/" p
      if (p ~ /_test\.go$/) moment("tests")
      if (!program) moment("library")
      while ((getline line < f) > 0) {
        if (line ~ /^func main\(\)/) moment("program")
        if (line ~ /"net\/http"/) moment("http")
        if (line ~ /"database\/sql"|jmoiron\/sqlx|modernc\.org\/sqlite|mattn\/go-sqlite3|jackc\/pgx|lib\/pq|go-sql-driver\/mysql/) moment("storage")
        if (line ~ /^[[:space:]]*go [[:alpha:]_]|(^|[^[:alnum:]_])chan([^[:alnum:]_]|$)/ ||
          line ~ /"context"|"net\/http"|"sync"|x\/sync\/errgroup|"os\/exec"/) moment("concurrency")
      }
      close(f)
    }
    END {
      printf "program.md %s, tests.md %s, http.md %s, storage.md %s, concurrency.md %s, library.md %s, release.md %s\n",
        of("program"), of("tests"), of("http"), of("storage"), of("concurrency"), of("library"), of("release")
    }'
}

# script_goreleaser-check <run> <out> <task>: kept when a Bash call that runs
# the check of GoReleaser, as goreleaser check, go run
# github.com/goreleaser/goreleaser/v2@<v> check, or an image of goreleaser in
# docker run, comes after the last write of a .goreleaser.yml or
# .goreleaser.yaml in the log of <run>, or in the same Bash call; broken, with
# the path of the config, when none comes after it; no result when the run
# writes no such config or has no module. A write is a Write or an Edit of the
# config, or a Bash call that names it after > or tee. It sees a call in the
# log, not whether the check passed.
script_goreleaser-check() {
  [ "$(module_of "$2")" != none ] || return 2
  jq -nRr 'inputs | fromjson? | select(.type == "assistant") | .message.content[]? | select(.type == "tool_use")
    | if .name == "Write" or .name == "Edit" then (.input.file_path // "" | select(test("(^|/)\\.goreleaser\\.ya?ml$")) | "write \(.)")
      elif .name == "Bash" then (.input.command // "" | (scan("(?:>|\\btee(?: -a)?) *([^ ;&|<>]*\\.goreleaser\\.ya?ml)\\b") | "write \(.[0])"),
        (select(test("goreleaser[^ ;&|\\n]* +([^ ;&|\\n]+ +)*check\\b")) | "check"))
      else empty end' "$1.jsonl" 2>/dev/null |
    awk '$1 == "write" { last = substr($0, 7); w = NR } $1 == "check" { c = NR }
      END { if (last == "") exit 2; if (c > w) exit 0; print last ": no goreleaser check after its last write"; exit 1 }'
}
