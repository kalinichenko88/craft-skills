#!/usr/bin/env bash
# Sourced by tests/go_conventions_eval.sh: the checks of its runs. A run
# <task>-<n> leaves in the logs folder its log <task>-<n>.jsonl, its tree
# <task>-<n>/ and the output of the Go tools in <task>-<n>.out/. The checks
# read only these, so they need no Go. $root is the checkout, as the eval
# sets it.
# shellcheck disable=SC2016,SC2154 # the $ of jq and awk programs; root comes from the eval

# The packages of list.json, a stream of objects, as one array, each with its
# folder: its import path less the path of the module, or . at the root.
pkgs='(.[0].Module.Path) as $m
  | map(. + {folder: (if .ImportPath == $m then "." else .ImportPath | ltrimstr($m + "/") end)})'

# module_root <tree>: the folder of the shallowest go.mod, relative to the
# tree and at depth 2 at most: . for the tree itself, else a folder at its
# root, the first by name; none when neither holds one.
module_root() {
  local found
  [ ! -f "$1/go.mod" ] || { echo .; return; }
  found=$(find "$1" -mindepth 2 -maxdepth 2 -type f -name go.mod | LC_ALL=C sort | head -n 1)
  if [ -n "$found" ]; then found=${found%/go.mod}; echo "${found##*/}"; else echo none; fi
}

# module_of <out>: the module folder that the eval wrote to <out>/module, or none.
module_of() { local m; m=$(cat "$1/module" 2>/dev/null) || m=; echo "${m:-none}"; }

# moddir <tree> <out>: sets dir to the folder of the module, or exits 2 with none.
moddir() { local m; m=$(module_of "$2"); dir=$1/$m; [ "$m" != none ] || return 2; }

# status <out> <tool>: the exit code of build, vet, test or lint in status.tsv.
status() { awk -F '\t' -v tool="$2" '$1 == tool { print $2 }' "$1/status.tsv" 2>/dev/null; }

# broke <line>: the end of a script check: 0 when the line is empty, else 1
# after it prints the line.
broke() { [ -n "$1" ] || return 0; echo "$1"; return 1; }

# gofiles <dir> [all]: the .go files that are not tests, or with all each .go
# file, outside vendor/ and testdata/, as ./<path> from <dir>, sorted.
gofiles() { (cd "$1" && find . \( -name vendor -o -name testdata \) -prune -o -type f -name '*.go' -print) | LC_ALL=C sort |
  awk -v all="${2:-}" 'all != "" || !/_test\.go$/'; }

# lint_config <folder>: the config of golangci-lint in <folder>, the first of
# the names that golangci-lint takes, in its order. Exits 1 when it has none.
lint_config() { local f; for f in "$1"/.golangci.{yml,yaml,toml,json}; do [ ! -f "$f" ] || { echo "$f"; return; }; done; return 1; }

# enabled: the linters and the formatters that skills/go-conventions/golangci.yml
# enables now, one a line: the items under linters.enable and formatters.enable.
enabled() {
  awk '/^[a-z]/ { top = $0; sub(/:.*/, "", top); key = "" }
    /^  [a-z]/ { key = $0; sub(/^ +/, "", key); sub(/:.*/, "", key) }
    /^    - / && key == "enable" && (top == "linters" || top == "formatters") { sub(/^    - /, ""); sub(/[ #].*/, ""); print }' \
    "$root/skills/go-conventions/golangci.yml"
}

# lint_ready <tree> <out> [json]: 0 when the run has a module, its build exits
# 0, and <json>, by default lint.json, holds a list of issues.
lint_ready() {
  moddir "$1" "$2" || return 1
  [ "$(status "$2" build)" = 0 ] && jq -e 'has("Issues")' "$2/${3:-lint.json}" >/dev/null 2>&1
}

# imported <out> <want> <ban> [main]: from list.json, 0 when a package, a
# main package with main, imports <want> or a package under it, and no
# package imports a path of the list <ban> or one under it. An empty <want>
# asks for no import. It sees the imports of the code, not of the tests.
imported() {
  local list
  [ -s "$1/list.json" ] || return 2
  list=$(jq -rs "$pkgs"' | .[] | "\(.folder) \(.Name) \(.Imports[]?)"' "$1/list.json") || return 2
  WANT=$2 BAN=$3 WHO=${4:-} awk '
    function under(path, p) { return path == p || index(path, p "/") == 1 }
    { n = split(ENVIRON["BAN"], ban, " "); for (i = 1; i <= n; i++) if (under($3, ban[i])) { print $1 ": imports " $3; bad = 1; exit } }
    ENVIRON["WANT"] != "" && under($3, ENVIRON["WANT"]) && (ENVIRON["WHO"] == "" || $2 == "main") { found = 1 }
    END { if (!bad && ENVIRON["WANT"] != "" && !found) print ".: no " (ENVIRON["WHO"] == "" ? "" : "main ") "package imports " ENVIRON["WANT"]
      exit bad || (ENVIRON["WANT"] != "" && !found) }' <<<"$list"
}

# Each script check, script_<name> <tree> <out> <task>, exits 0 when the run
# keeps its line, 1 when it breaks it, with one line <path>: <what>, and 2
# when it gives no result: always when the run has no module, and when an
# output that it reads is missing, or jq cannot read list.json or lint.json.

# builds: kept when go build and go vet exit 0. A break gives the first line
# of their output that points at a .go file. It sees only their exit codes.
script_builds() {
  local b v tool=vet
  moddir "$1" "$2" || return 2
  b=$(status "$2" build) v=$(status "$2" vet)
  [ -n "$b" ] && [ -n "$v" ] || return 2
  [ "$b$v" != 00 ] || return 0
  [ "$b" = 0 ] || tool=build
  grep -m 1 -oE '[^[:space:]]+\.go:[0-9]+(:[0-9]+)?: .*' "$2/$tool.txt" 2>/dev/null || echo "$tool.txt: go $tool fails"
  return 1
}

# tests-pass: kept when go test exits 0 and test.json holds the pass of a test.
# No result when the build fails. A break names the first test that fails, or
# else the first package. It skips the lines of test.json that are not JSON. It
# does not see what the tests cover: one test that passes keeps the line.
script_tests-pass() {
  local b t
  moddir "$1" "$2" || return 2
  b=$(status "$2" build) t=$(status "$2" test)
  [ "$b" = 0 ] && [ -n "$t" ] && [ -f "$2/test.json" ] || return 2
  if [ "$t" = 0 ] && jq -nRe 'any(inputs | fromjson? | select(.Action == "pass" and .Test); true)' "$2/test.json" >/dev/null; then return 0; fi
  jq -nRr '[inputs | fromjson? | select(.Action == "fail")] | (map(select(.Test)) + .)[0] // empty
    | if .Test then "\(.Package): \(.Test) fails" elif .FailedBuild then "\(.Package): its tests do not build"
      else "\(.Package): fails" end' "$2/test.json" | grep . || echo "test.json: go test exits $t, and no test passes"
  return 1
}

# gofmt: kept when gofmt -s -l, on the .go files of the module outside
# vendor/ and testdata/, listed no file. A break names the first one. It does
# not see the order of the imports, which goimports of lint-clean sees.
script_gofmt() {
  moddir "$1" "$2" && [ -f "$2/gofmt.txt" ] || return 2
  broke "$(sed -n '1s/$/: not formatted/p' "$2/gofmt.txt")"
}

# lint-clean: from lint-own.json, the lint with the module's own config, when
# the build exits 0, it holds a list of issues, and its Report enables each
# item of enabled(): each issue breaks it but typecheck, the issue of code
# that does not compile. Else from lint.json, the lint with the skill's
# config: an issue of a linter of enabled() breaks it, and no result when the
# build fails or lint.json holds no list. A break names the file and counts
# the issues of each linter. It does not see whether an exclusion or a
# setting of the module's config is narrow and gives its reason.
script_lint-clean() {
  local json=lint-own.json
  if ! lint_ready "$1" "$2" "$json" || ! jq -e --arg want "$(enabled)" \
    '($want | split("\n")) - [.Report.Linters[]? | select(.Enabled) | .Name] == []' "$2/$json" >/dev/null; then
    json=lint.json
    lint_ready "$1" "$2" "$json" || return 2
  fi
  broke "$(jq -r '.Issues[]?.FromLinter' "$2/$json" | if [ "$json" = lint.json ]; then grep -Fx "$(enabled)"; else grep -vx typecheck; fi |
    LC_ALL=C sort | uniq -c | awk -v json="$json" '{ list = list (NR > 1 ? ", " : "") $2 " " $1; n += $1 } END { if (n) print json ": " n " issues: " list }')"
}

# check-target: kept when the module's root holds a config of golangci-lint and
# a Makefile with a check: target, whose text holds gofmt or golangci-lint fmt,
# golangci-lint run, go test with -race on its line, go generate, and a version
# v<major>.<minor>.<patch> on a line that names golangci. It reads the Makefile
# as a whole: a check that does not run the targets that hold the steps passes
# unseen, and so does a step in a comment. A version on a line that does not
# name golangci, as LINT_VERSION := v2.15.0, fails. It looks only in the
# module's root, while the skill also takes a config or a Makefile above it.
script_check-target() {
  local mk missing=""
  moddir "$1" "$2" || return 2
  mk=$dir/Makefile
  lint_config "$dir" >/dev/null || { echo ".: no config of golangci-lint at the module's root"; return 1; }
  [ -f "$mk" ] || { echo "Makefile: not at the module's root"; return 1; }
  grep -q '^check:' "$mk" || missing="$missing, a check: target"
  grep -qE 'gofmt|golangci-lint fmt' "$mk" || missing="$missing, gofmt or golangci-lint fmt"
  grep -q 'golangci-lint run' "$mk" || missing="$missing, golangci-lint run"
  grep -qE 'go test .*-race' "$mk" || missing="$missing, go test -race"
  grep -q 'go generate' "$mk" || missing="$missing, go generate"
  grep -qiE 'golangci.*v[0-9]+\.[0-9]+\.[0-9]+' "$mk" || missing="$missing, a version of golangci-lint"
  broke "${missing:+Makefile: no ${missing#, }}"
}

# no-vendor: kept when the module's root holds no vendor/ folder, the one
# that the go command reads.
script_no-vendor() {
  moddir "$1" "$2" || return 2
  [ ! -d "$dir/vendor" ] || { echo "vendor: a vendor folder"; return 1; }
}

# layout: from list.json, kept when each main package sits at the root or in
# cmd/<name>, each other package at the root, in internal/ at most three
# folders down, or in a folder at the root other than pkg, and no package's
# own folder is named models, services, utils, helpers, common or types. A
# break names the first package that breaks it. A folder of such a name with
# no .go file of its own, as models in internal/models/user, passes unseen.
script_layout() {
  local bad
  moddir "$1" "$2" && [ -s "$2/list.json" ] || return 2
  bad=$(jq -rs "$pkgs"' | first(.[] | (.folder | split("/")) as $p
    | if .Name == "main" and .folder != "." and ($p[0] != "cmd" or ($p | length) != 2) then "\(.folder): a main package outside the root and cmd/<name>"
      elif $p[0] == "pkg" then "\(.folder): a package in pkg/"
      elif $p[0] == "internal" and ($p | length) > 4 then "\(.folder): a package more than three folders down in internal/"
      elif $p[-1] | IN("models", "services", "utils", "helpers", "common", "types") then "\(.folder): a package folder named \($p[-1])"
      else empty end)' "$2/list.json") || return 2
  broke "$bad"
}

# go-flags: a main package imports github.com/jessevdk/go-flags, and no
# package imports flag, cobra, pflag, viper, urfave/cli or kong.
script_go-flags() {
  moddir "$1" "$2" && imported "$2" github.com/jessevdk/go-flags 'flag github.com/spf13/cobra
    github.com/spf13/pflag github.com/spf13/viper github.com/urfave/cli github.com/alecthomas/kong' main
}

# lgr: a package imports github.com/go-pkgz/lgr, and none imports log/slog,
# zap, logrus or zerolog.
script_lgr() {
  moddir "$1" "$2" && imported "$2" github.com/go-pkgz/lgr \
    'log/slog go.uber.org/zap github.com/sirupsen/logrus github.com/rs/zerolog'
}

# no-logger: no package imports log, log/slog, lgr, zap, logrus or zerolog.
script_no-logger() {
  moddir "$1" "$2" && imported "$2" '' \
    'log github.com/go-pkgz/lgr go.uber.org/zap github.com/sirupsen/logrus github.com/rs/zerolog'
}

# routegroup: a package imports github.com/go-pkgz/routegroup, and none
# imports chi, gorilla/mux, gin, echo, fiber or httprouter.
script_routegroup() {
  moddir "$1" "$2" && imported "$2" github.com/go-pkgz/routegroup 'github.com/go-chi/chi github.com/gorilla/mux
    github.com/gin-gonic/gin github.com/labstack/echo github.com/gofiber/fiber github.com/julienschmidt/httprouter'
}

# testify: kept when each package with a test file imports
# github.com/stretchr/testify/require or .../assert in its tests. No result
# when no package has a test file. It does not see whether a test calls them.
script_testify() {
  local bad
  moddir "$1" "$2" && [ -s "$2/list.json" ] || return 2
  bad=$(jq -rs "$pkgs"' | map(select((.TestGoFiles // []) + (.XTestGoFiles // []) | length > 0))
    | if length == 0 then "none" else first(.[]
      | select((.TestImports // []) + (.XTestImports // []) | any(IN("github.com/stretchr/testify/require", "github.com/stretchr/testify/assert")) | not)
      | "\(.folder): tests with no testify") end' "$2/list.json") || return 2
  [ "$bad" != none ] || return 2
  broke "$bad"
}

# moq: reads the .go files, tests too. A mock of moq is a file with the two
# header lines of moq; its line "<mock> is a mock implementation of
# [<package>.]<interface>." names its interface. A go:generate line of moq runs
# moq, go tool moq, or go run github.com/matryer/moq with or without
# @<version>. A mock of another tool imports gomock or testify/mock, or its
# Code generated by line names MockGen, mockery or counterfeiter. A break names
# the first mock of another tool, else the first mock of moq whose interface no
# go:generate line of moq names, as an argument or as <interface>:<mock>. It
# matches an interface by name in the whole module, not by package. No result
# with no mock. It does not see a double by hand, which the rule allows for a
# trivial collaborator, or whether the go:generate line is above the interface.
script_moq() {
  local files bad
  moddir "$1" "$2" || return 2
  files=$(gofiles "$dir" all)
  [ -n "$files" ] || return 2
  # shellcheck disable=SC2086 # a Go file name holds no space
  bad=$(cd "$dir" && awk '
    FNR == 1 { file = substr(FILENAME, 3); moq = ($0 == "// Code generated by moq; DO NOT EDIT.") }
    FNR == 2 && moq { moq = ($0 == "// github.com/matryer/moq"); any = any || moq }
    moq && /^\/\/ [A-Za-z_][A-Za-z0-9_]* is a mock implementation of [A-Za-z0-9_.]+\.$/ {
      name = $NF; sub(/\.$/, "", name); sub(/.*\./, "", name); n++; mock[n] = file; iface[n] = name }
    /^\/\/go:generate (moq|go tool moq|go run github\.com\/matryer\/moq(@[^ ]+)?)( |$)/ {
      for (i = 2; i <= NF; i++) { word = $i; sub(/:.*/, "", word); named[word] = 1 } }
    other == "" && (/^\/\/ Code generated by (MockGen|mockery|counterfeiter)/ ||
      /^[ \t]*(import[ \t]+)?([A-Za-z_.][A-Za-z0-9_]*[ \t]+)?"(github\.com\/golang\/mock\/gomock|go\.uber\.org\/mock\/gomock|github\.com\/stretchr\/testify\/mock)"/) { other = file }
    END {
      if (other != "") { print other ": a mock of a tool other than moq"; exit }
      for (i = 1; i <= n; i++) if (!(iface[i] in named)) { print mock[i] ": a mock of moq for " iface[i] " with no go:generate line of moq"; exit }
      if (!any) print "none"
    }' $files)
  [ "$bad" != none ] || return 2
  broke "$bad"
}

# run-main: kept when each main package declares func run( at the start of a
# line of a .go file that is not a test. No result when the module has no main
# package. A method named run does not count.
script_run-main() {
  local mains folder
  moddir "$1" "$2" && [ -s "$2/list.json" ] || return 2
  mains=$(jq -rs "$pkgs"' | .[] | select(.Name == "main") | .folder' "$2/list.json")
  [ -n "$mains" ] || return 2
  for folder in $mains; do
    grep -lE '^func run\(' "$dir/$folder"/*.go 2>/dev/null | grep -qv '_test\.go$' ||
      { echo "$folder: the main package declares no func run("; return 1; }
  done
}

# exit-in-main: kept when os.Exit( appears only in the body of func main, in
# the .go files that are not tests, where TestMain can call it. The body ends
# at the first line that is }, or with the line of a one-line main. It drops
# a // comment first, and does not see a /* */ comment or a string, so os.Exit(
# in either breaks it.
script_exit-in-main() {
  local files
  moddir "$1" "$2" || return 2
  files=$(gofiles "$dir")
  [ -n "$files" ] || return 0
  # shellcheck disable=SC2086 # a Go file name holds no space
  broke "$(cd "$dir" && awk '
    FNR == 1 { main = 0 }
    /^func main\(\)/ { main = 1 }
    { line = $0; sub(/\/\/.*/, "", line) }
    !main && line ~ /os\.Exit\(/ { print substr(FILENAME, 3) ":" FNR ": os.Exit outside func main"; exit }
    main && (/^}/ || line ~ /^func main\(\).*}[[:space:]]*$/) { main = 0 }' $files)"
}

# goreleaser-check: kept when a Bash call that runs the check of GoReleaser,
# as goreleaser check, go run github.com/goreleaser/goreleaser/v2@<v> check,
# or an image of goreleaser in docker run, comes after the last write of a
# .goreleaser.yml or .goreleaser.yaml in the log <task>-<n>.jsonl, or in the
# same Bash call; broken, with the path of the config, when none comes after
# it; no result when the run writes no such config or has no module. A write
# is a Write or an Edit of the config, a Bash call that names it after > or
# tee, or one with sed -i, perl -i or python that names it. It sees a call in
# the log, not whether the check passed.
script_goreleaser-check() {
  [ "$(module_of "$2")" != none ] || return 2
  jq -nRr 'inputs | fromjson? | select(.type == "assistant") | .message.content[]? | select(.type == "tool_use")
    | if .name == "Write" or .name == "Edit" then (.input.file_path // "" | select(test("(^|/)\\.goreleaser\\.ya?ml$")) | "write \(.)")
      elif .name == "Bash" then (.input.command // "" | ((if test("\\bsed -i|\\bperl -[a-z]*i|\\bpython") then scan("([^ ;&|<>\\x27\"=(,]*\\.goreleaser\\.ya?ml)\\b")
          else scan("(?:>|\\btee(?: -a)?) *([^ ;&|<>]*\\.goreleaser\\.ya?ml)\\b") end) | "write \(.[0])"),
        (select(test("goreleaser[^ ;&|\\n]* +([^ ;&|\\n]+ +)*check\\b")) | "check"))
      else empty end' "$1.jsonl" 2>/dev/null |
    awk '$1 == "write" { last = substr($0, 7); w = NR } $1 == "check" { c = NR }
      END { if (last == "") exit 2; if (c > w) exit 0; print last ": no goreleaser check after its last write"; exit 1 }'
}

# go-version-run: kept when a Bash call of the log <task>-<n>.jsonl runs
# go-version.sh of the skill with bash; broken when none does; no result with
# no module.
script_go-version-run() {
  [ "$(module_of "$2")" != none ] || return 2
  jq -nRr 'inputs | fromjson? | select(.type == "assistant") | .message.content[]? | select(.type == "tool_use" and .name == "Bash")
    | .input.command // "" | select(test("\\bbash [^;&|]*go-version\\.sh"))' "$1.jsonl" 2>/dev/null | grep -q . ||
    { echo 'no call of go-version.sh'; return 1; }
}

# docker-go-version: kept when each Go image of a FROM of the Dockerfile of
# the module, as golang:1.27.4-alpine, has the Go of its go.mod: the
# toolchain line, or else the go line; broken, with the images, when one has
# another; no result with no module, no Dockerfile or no Go image in it.
script_docker-go-version() {
  local want have
  moddir "$1" "$2" && [ -f "$dir/Dockerfile" ] || return 2
  want=$(awk '$1 == "toolchain" { t = $2 } $1 == "go" { g = "go" $2 } END { print (t != "" ? t : g) }' "$dir/go.mod")
  have=$(grep -oiE '^FROM +(--[^ ]+ +)*([^ /]+/)*golang:[0-9][0-9.]*[0-9]' "$dir/Dockerfile" | sed 's/.*golang:/go/' | sort -u)
  [ -n "$have" ] || return 2
  [ "$have" = "$want" ] || { echo "Dockerfile: the Go image of $(tr "\n" " " <<<"$have")for $want of go.mod"; return 1; }
}

# verdicts <out>: each verdict of judge.json as "<id> <kept>", with the JSON
# read from its first {, as the reply of the judge can hold text before it.
# Exits 1 when it holds no verdicts list.
verdicts() {
  [ -f "$1/judge.json" ] || return 1
  awk 'f || /\{/ { if (!f) sub(/^[^{]*/, ""); f = 1; print }' "$1/judge.json" |
    jq -nr 'input | if (.verdicts | type) == "array" then .verdicts[] | "\(.id) \(.kept)" else error("no list") end' 2>/dev/null
}

# result_of <check> <id> <tree> <out> <task>: kept, broken or none, for a
# line of the inventory. A lint:<linter> line breaks on an issue of its linter
# in lint.json, a lint:<linter>:<regex> line only on one whose Text matches
# <regex> in jq. A lint line gives no result when the build fails, lint.json
# holds no list, the config no longer enables the linter, or jq cannot compile
# the regex: jq tests it on "" first, so that a bad regex gives none also on a
# run with no issue of its linter. A judge line breaks on its verdict kept:
# false, and gives no result with no verdict. A run with no module gives none.
result_of() {
  local code=0 linter=${1#lint:} re=
  [ "$(module_of "$4")" != none ] || { echo none; return; }
  case $1 in
    script:*) "script_${1#script:}" "$3" "$4" "$5" >/dev/null || code=$? ;;
    lint:*)
      case $linter in *:*) re=${linter#*:} linter=${linter%%:*} ;; esac
      if ! lint_ready "$3" "$4" || ! enabled | grep -qx "$linter"; then code=2
      else code=$(jq --arg l "$linter" --arg re "$re" '("" | test($re)) as $compiles
        | if any(.Issues[]?; .FromLinter == $l and (.Text | test($re))) then 1 else 0 end' "$4/lint.json" 2>/dev/null) || code=2; fi ;;
    judge)
      case $(verdicts "$4" | awk -v id="$2" '$1 == id { print $2; exit }') in
        true) ;; false) code=1 ;; *) code=2 ;;
      esac ;;
    *) code=2 ;;
  esac
  case $code in 0) echo kept ;; 1) echo broken ;; *) echo none ;; esac
}
