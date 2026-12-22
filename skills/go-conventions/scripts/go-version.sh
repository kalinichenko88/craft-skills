#!/usr/bin/env bash
# Compares the Go of this machine with the Go that go.mod names. go.mod is the
# one source of the Go version of a module: CI takes it from there, and the
# machine needs the same Go.
#
#   go-version.sh [<module folder, default .>]
#
# The Go of go.mod is its toolchain line, as go1.27.5, or else its go line, as
# go 1.27.5. The Go of the machine is the installed one, as
# GOTOOLCHAIN=local go env GOVERSION gives it, not one that the go command
# downloads for go.mod. It prints "ok: <version>" and exits 0 when the two
# are the same. It prints "ok: a library ..." and exits 0 in a module with no
# package main outside testdata/ and _ folders: there the go line is the
# oldest Go that the library supports, as step 1 of library.md says. Else it
# prints "mismatch: this machine runs <version>, and go.mod names <version>"
# and exits 1. It changes nothing. It exits 2 for a wrong call, a folder with
# no go.mod, or no go on PATH.
#
# Needs bash, awk, grep and go.

set -euo pipefail

[ $# -le 1 ] || {
  sed -n "s/^#   ${0##*/}/usage: ${0##*/}/p" "$0" >&2
  exit 2
}
dir=${1:-.}
[ -f "$dir/go.mod" ] || { echo "go-version.sh: no go.mod in $dir" >&2; exit 2; }
command -v go >/dev/null || { echo "go-version.sh: no go on PATH" >&2; exit 2; }
if ! grep -rqx --include='*.go' --exclude-dir=testdata --exclude-dir='_*' 'package main' "$dir"; then
  echo "ok: a library, whose go line is the oldest Go that it supports"
  exit 0
fi
want=$(awk '$1 == "toolchain" { t = $2 } $1 == "go" { g = "go" $2 } END { print (t != "" ? t : g) }' "$dir/go.mod")
have=$(cd "$dir" && GOTOOLCHAIN=local go env GOVERSION)
if [ "$have" = "$want" ]; then
  echo "ok: $have"
else
  echo "mismatch: this machine runs $have, and go.mod names $want"
  exit 1
fi
