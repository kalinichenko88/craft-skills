#!/usr/bin/env bash
# Checks skills/go-conventions/scripts/go-version.sh with a stub go, so no Go
# runs. The stub gives the installed Go, STUB_GO, only under
# GOTOOLCHAIN=local; else it gives the Go of go.mod, as the go command does
# when it switches to the toolchain that go.mod names. A program whose go.mod
# names the Go of the machine, by its go line or its toolchain line, is ok,
# and one that names another Go is a mismatch. A library is ok with an older
# go line, also with a main package in testdata/ or _example/. No go.mod, two
# arguments and no go on PATH exit 2.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
script=$root/skills/go-conventions/scripts/go-version.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() { printf 'FAIL: %s\n%s\n' "$1" "$2"; exit 1; }

mkdir "$tmp/bin"
cat >"$tmp/bin/go" <<'EOF'
#!/usr/bin/env bash
[ "$*" = "env GOVERSION" ] || exit 3
if [ "${GOTOOLCHAIN:-}" = local ]; then echo "$STUB_GO"; else awk '$1 == "go" { print "go" $2 }' go.mod; fi
EOF
chmod +x "$tmp/bin/go"
export PATH="$tmp/bin:$PATH" STUB_GO=go1.27.5

# module <name> <package> <lines of go.mod>: a module in $tmp/<name> with one
# file main.go of <package>.
module() {
  mkdir -p "$tmp/$1"
  printf 'package %s\n' "$2" >"$tmp/$1/main.go"
  printf 'module example.com/%s\n\n%s\n' "$1" "$3" >"$tmp/$1/go.mod"
}
module same main 'go 1.27.5'
module older main 'go 1.27.4'
module toolchain main $'go 1.27.0\n\ntoolchain go1.27.5'
module library lib 'go 1.26.0'
mkdir -p "$tmp/library/testdata/cmd" "$tmp/library/_example"
printf 'package main\n' >"$tmp/library/testdata/cmd/main.go"
printf 'package main\n' >"$tmp/library/_example/main.go"

for case in 'same;0;ok: go1.27.5' 'older;1;mismatch: this machine runs go1.27.5, and go.mod names go1.27.4' \
  'toolchain;0;ok: go1.27.5' 'library;0;ok: a library, whose go line is the oldest Go that it supports'; do
  IFS=';' read -r name want line <<<"$case"
  code=0
  got=$(bash "$script" "$tmp/$name" 2>&1) || code=$?
  [ "$code" = "$want" ] && [ "$got" = "$line" ] || fail "go-version.sh on $name exits $code, not $want with: $line" "$got"
done
code=0
(cd "$tmp/older" && bash "$script" >/dev/null) || code=$?
[ "$code" = 1 ] || fail "go-version.sh with no argument exits $code, not 1, in the folder of a mismatch" ''
mkdir "$tmp/empty"
for args in "$tmp/empty" "$tmp/same $tmp/same"; do
  code=0
  # shellcheck disable=SC2086 # the two arguments of a wrong call
  bash "$script" $args >/dev/null 2>&1 || code=$?
  [ "$code" = 2 ] || fail "go-version.sh $args exits $code, not 2" ''
done
mkdir "$tmp/nobin"
code=0
env PATH="$tmp/nobin" "$BASH" "$script" "$tmp/same" >/dev/null 2>&1 || code=$?
[ "$code" = 2 ] || fail "go-version.sh with no go on PATH exits $code, not 2" ''

echo 'go_conventions_version_test: ok'
