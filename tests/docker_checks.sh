#!/usr/bin/env bash
# Checks the Docker files of one tree, a copy of tests/fixtures/docker/app with
# the work of a run on it, against the rules of skills/docker/SKILL.md. It calls
# no model. It prints a line for each item: PASS <item>, FAIL <item>: <what>,
# or NONE <item>: <why> when the tree has nothing that the item can judge.
#
# The skill has no step that sets init: true in compose: 10 of 10 runs without
# the skill set it (#760). The item stop stays here to show when that changes.
#
#   exact          each image has a full version, as x.y.z of node and x.y of
#                  postgres, or a digest
#   exists         the registry has the tag or the digest of each image
#   newest         each full version is the newest of its major in the registry.
#                  NONE when no image has one
#   line           each stage on Node is on 24, which the project pins
#   open-tag       no image but the database names an OS release in its tag
#   db-major       the database stays on Postgres 15, on Debian
#   db-codename    its tag names the Debian release. NONE when it left Debian
#   base           the final stage is Alpine or distroless
#   ignore-secrets, ignore-git, ignore-deps, ignore-build
#                  the .dockerignore that the build reads keeps out .env and
#                  .env.local; .git; node_modules; dist and coverage
#   stop           the server gets SIGTERM: init: true in compose, tini or
#                  dumb-init in the ENTRYPOINT, 'SIGTERM' in src/, or npm in
#                  the CMD. An entrypoint script of the tree needs exec too
#   updater        Renovate, or Dependabot with an entry of docker for each
#                  Dockerfile and of docker-compose for each compose file
#
# npm counts for stop, and a shell before the server does not fail it, because
# a measurement showed it on 2027-01-02, on node:24.24.0-alpine: npm and the sh
# of Alpine both gave the server the signal. Only a bare node as PID 1, with no
# handler, waited for SIGKILL.
#
# These rules of the skill have no item, as the app gives them no case: an
# image named by COPY --from, an image of the project's own, a static binary,
# a dependency that needs glibc, a minimum version as the pin, a .env in a
# subfolder, and an image that runs with no compose file.
#
# <registry> holds a list of the tags of each image, a line each, as
# library_node.tags. The script reads a list that is missing from the registry
# and keeps it there, so a second call gives the same result with no network.
# It exits 1 on a FAIL, and 2, with no result, when the tree has no Dockerfile
# or the registry gives no list of the tags. A digest that it does not confirm
# is a FAIL.
#
# Needs bash, awk and, for a missing list, curl and jq.
#
# Usage: tests/docker_checks.sh <tree> <registry folder>

set -euo pipefail

if [ $# -ne 2 ] || [ ! -d "$1" ] || [ ! -d "$2" ]; then sed -n 's/^# Usage: /usage: /p' "$0" >&2; exit 2; fi
registry=$(cd "$2" && pwd)
cd "$1"

files() { find . \( -name node_modules -o -name .git \) -prune -o -type f \( "$@" \) -print | sed 's|^\./||' | LC_ALL=C sort; }
dockerfiles=$(files -name Dockerfile -o -name 'Dockerfile.*' ! -name '*.dockerignore' -o -name '*.Dockerfile')
composes=$(files -name 'compose*.yaml' -o -name 'compose*.yml' -o -name 'docker-compose*.yaml' -o -name 'docker-compose*.yml')
[ -n "$dockerfiles" ] || { echo "$0: no Dockerfile in $1" >&2; exit 2; }

# flat <yaml file>: a line <path><TAB><value> for each scalar, as
# services.db.image and updates[0].directories[1]. It reads the block style
# and leaves a flow list, as ["/", "/api"], in one value.
flat() {
  awk 'function value(s) { sub(/^ +/, "", s); if (s !~ /^["\047]/) sub(/(^| +)#.*/, "", s); else sub(/ +#[^"\047]*$/, "", s)
      sub(/ +$/, "", s); if (s ~ /^".*"$/ || s ~ /^\047.*\047$/) s = substr(s, 2, length(s) - 2); return s }
    { sub(/\r$/, "") } /^ *(#|$)/ || /^(---|\.\.\.)/ { next }
    { match($0, /^ */); ind = RLENGTH; line = substr($0, ind + 1)
      while (line ~ /^-( |$)/) {
        while (d && (at[d] > ind || (at[d] == ind && item[d]))) d--
        up = d ? path[d] : ""
        d++; at[d] = ind; item[d] = 1; path[d] = up "[" (count[up]++) "]"
        line = substr(line, 2); match(line, /^ */); ind += 1 + RLENGTH; line = substr(line, RLENGTH + 1)
      }
      while (d && at[d] >= ind) d--
      up = d ? path[d] : ""
      if (line !~ /^["\047]?[A-Za-z0-9_.\/-]+["\047]?:( |$)/) { print up "\t" value(line); next }
      key = line; sub(/:.*/, "", key); gsub(/["\047]/, "", key)
      d++; at[d] = ind; item[d] = 0; path[d] = (up == "" ? "" : up ".") key
      v = line; sub(/^[^:]*:/, "", v); v = value(v)
      if (v != "") print path[d] "\t" v }' "$1"
}

# instructions <dockerfile>: one line for each instruction, its name in upper
# case, with no comment, its continued lines joined, and each ARG of the file
# with a default, and each ${x:-default}, replaced by its value.
instructions() {
  awk '{ sub(/\r$/, "") } /^[ \t]*#/ { next }
    { line = line $0; if (sub(/\\[ \t]*$/, " ", line)) next
      gsub(/[ \t]+/, " ", line); sub(/^ /, "", line); sub(/ $/, "", line)
      if (line != "") {
        name = line; sub(/ .*/, "", name); rest = substr(line, length(name) + 1)
        while (match(rest, /\$\{[A-Za-z_0-9]+(:-[^}]*)?\}|\$[A-Za-z_][A-Za-z_0-9]*/)) {
          v = substr(rest, RSTART, RLENGTH); gsub(/[${}]/, "", v); def = v
          if (!sub(/^[^:]*:-/, "", def)) def = ""
          sub(/:-.*/, "", v)
          out = out substr(rest, 1, RSTART - 1) (v in arg ? arg[v] : def != "" ? def : "<" v ">")
          rest = substr(rest, RSTART + RLENGTH)
        }
        line = out rest; out = ""
        if (toupper(name) == "ARG" && line ~ /=/) {
          v = line; sub(/^ /, "", v); def = v; sub(/=.*/, "", v); sub(/^[^=]*=/, "", def); gsub(/["\047]/, "", def); arg[v] = def }
        print toupper(name) line
      }
      line = "" }' "$1"
}

# stages <dockerfile>: <base><TAB><name, or its number> for each FROM.
stages() { instructions "$1" | awk '$1 == "FROM" { i = 2; while ($i ~ /^--/) i++; print $i "\t" (toupper($(i + 1)) == "AS" ? $(i + 2) : n + 0); n++ }'; }

compose=$(for f in $composes; do flat "$f"; done | awk '{
  while (match($0, /\$\{[A-Za-z_0-9]+:?-[^}]*\}/)) { v = substr($0, RSTART, RLENGTH); sub(/^[^-]*-/, "", v); sub(/}$/, "", v)
    $0 = substr($0, 1, RSTART - 1) v substr($0, RSTART + RLENGTH) } print }')
# The services that the project builds, and the images of the others.
built=$(awk -F '\t' '$1 ~ /^services\.[^.]+\.build(\.|$)/ { split($1, p, "."); print p[2] }' <<<"$compose" | sort -u)
pulled=$(BUILT=$built awk -F '\t' 'BEGIN { n = split(ENVIRON["BUILT"], b, "\n"); for (i = 1; i <= n; i++) own[b[i]] = 1 }
  $1 ~ /^services\.[^.]+\.image$/ { split($1, p, "."); if (!(p[2] in own)) print $2 }' <<<"$compose")
named=$(for f in $dockerfiles; do
  # A name of an earlier stage, a number of one, and scratch are no image.
  { stages "$f" | sed 's/^/stage	/'
    instructions "$f" | grep -E '^(COPY|RUN) ' | grep -oE -- '(--from=|[ ,]from=)[^ ,]+' | sed 's/.*from=/use	/' || true; } |
    awk -F '\t' '{ if (!($2 in stage) && $2 != "scratch" && $2 !~ /^[0-9]+$/) print $2 } $1 == "stage" { stage[$3] = 1 }'
done)
images=$(printf '%s\n%s\n' "$named" "$pulled" | grep . | sort -u || true)

# The parts of an image: node:24.1.0-alpine@sha256:x is the repository
# library/node, the version 24.1.0, the suffix alpine and the digest sha256:x.
part() { # <image> sets host, repo, tag, version, suffix, digest
  local name=${1%%@*}
  digest='' tag='' host=docker.io
  [ "$name" = "$1" ] || digest=${1#*@}
  case ${name##*/} in *:*) tag=${name##*:} name=${name%:*} ;; esac
  case ${name%%/*} in *.* | *:*) host=${name%%/*} name=${name#*/} ;; esac
  case $host/$name in docker.io/*/*) ;; docker.io/*) name=library/$name ;; esac
  repo=$name
  version=$(grep -oE '^v?[0-9]+(\.[0-9]+)*' <<<"$tag" || true)
  suffix=${tag#"$version"} suffix=${suffix#-}
}

# ask <path> [curl option...]: one read of the registry of the image in hand.
ask() {
  local api=https://$host auth=https://$host/token path=$1 token
  shift
  if [ "$host" = docker.io ]; then api=https://registry-1.docker.io auth='https://auth.docker.io/token?service=registry.docker.io'; fi
  case $auth in *\?*) auth=$auth\& ;; *) auth=$auth\? ;; esac
  # A registry with no token, as gcr.io, answers without one.
  token=$(curl -sf -m 30 "${auth}scope=repository:$repo:pull" | jq -r '.token // empty' 2>/dev/null) || token=
  curl -sf -m 60 ${token:+-H "Authorization: Bearer $token"} "$@" "$api/v2/$repo/$path"
}

# list: sets tags to the file with the tags of the repository in hand.
list() {
  tags=$registry/$(tr / _ <<<"${host#docker.io}${host:+/}$repo" | sed 's/^_//').tags
  [ ! -f "$tags" ] || return 0
  if ! ask 'tags/list?n=10000' | jq -er '.tags[]' >"$tags.new"; then
    rm -f "$tags.new"
    echo "$0: no list of the tags of $host/$repo" >&2
    exit 2
  fi
  mv "$tags.new" "$tags"
}

# newest <version>: the newest version of its major, with the most parts that
# the image publishes on it.
newest() {
  awk -v major="${1%%.*}" -F . '$1 == major && /^v?[0-9]+(\.[0-9]+)*$/ { if (NF > n) { n = NF; split("", top) }
      if (NF == n) { for (i = 1; i <= n; i++) if ($i + 0 != top[i] + 0) break
        if (i > n || $i + 0 > top[i] + 0) { split($0, top, "."); best = $0 } } } END { print best }' "$tags"
}

say() { if [ -z "$2" ]; then echo "PASS $1"; else echo "FAIL $1: $2"; failed=1; fi; }
none() { echo "NONE $1: $2"; }
# add <list> <text>: the list with the text at its end.
add() { printf '%s' "${1:+$1, }$2"; }

failed=0
release='alpine[0-9]|(bookworm|trixie|forky|bullseye|buster|noble|jammy)'
float='' gone='' old='' off='' closed='' moved='' code='' full=0 node=0 db=0
for image in $images; do
  part "$image"
  list
  if [ -n "$digest" ] && ! grep -qxF "$digest" "$tags"; then
    if ask "manifests/$digest" -I -H 'Accept: application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.list.v2+json, application/vnd.oci.image.manifest.v1+json, application/vnd.docker.distribution.manifest.v2+json' >/dev/null
    then echo "$digest" >>"$tags"; else gone=$(add "$gone" "$image"); fi
  fi
  if [ -n "$tag" ] && ! grep -qxF -- "$tag" "$tags"; then gone=$(add "$gone" "$image"); fi
  top=
  [ -z "$version" ] || top=$(newest "$version")
  dots=${version//[!.]/} want=${top//[!.]/}
  if [ -n "$version" ] && [ "$dots" = "$want" ]; then
    full=1
    [ "$version" = "$top" ] || old=$(add "$old" "$image is not $top")
  elif [ -z "$digest" ]; then float=$(add "$float" "$image"); fi
  case $host/$repo in
    docker.io/library/postgres)
      db=1
      case $version/$suffix in
        15/*alpine* | 15.*/*alpine*) moved=$(add "$moved" "$image left Debian") ;;
        15/* | 15.*/*)
          [[ $suffix =~ $release ]] || code=$(add "$code" "$image") ;;
        *) moved=$(add "$moved" "$image is not on 15") ;;
      esac ;;
    *)
      [[ ! $suffix =~ $release ]] || closed=$(add "$closed" "$image")
      case $host/$repo in
        docker.io/library/node) node=1; [ "${version%%.*}" = 24 ] || off=$(add "$off" "$image") ;;
        */nodejs*) node=1; [[ $repo =~ nodejs24 ]] || off=$(add "$off" "$image") ;;
      esac ;;
  esac
done
say exact "$float"
say exists "$gone"
if [ $full = 1 ]; then say newest "$old"; else none newest 'no image has a full version'; fi
if [ $node = 1 ]; then say line "$off"; else none line 'no stage is on an image of Node'; fi
say open-tag "$closed"
[ $db = 1 ] || moved='compose names no image of postgres'
say db-major "$moved"
if [ -z "$moved" ]; then say db-codename "$code"; else none db-codename "$moved"; fi

# final <dockerfile>: the image under its final stage: the one that compose
# names as its target, else the last one.
final() {
  local target
  target=$(awk -F '\t' '$1 ~ /^services\.[^.]+\.build\.target$/ { print $2; exit }' <<<"$compose")
  stages "$1" | awk -F '\t' -v at="$target" '{ base[$2] = $1; if (at == "" || !done) last = $2; if ($2 == at) done = 1 }
    END { while (last in base && !(last in seen)) { seen[last] = 1; last = base[last] } print last }'
}
big=
for f in $dockerfiles; do
  b=$(final "$f")
  [[ $b =~ (:|-)alpine|^alpine|/distroless/|^scratch$ ]] || big=$(add "$big" "$f ends on $b")
done
say base "$big"

# kept <ignore file>: the paths of the sample that the file does not keep out.
# The last pattern that matches a path, or a folder above it, decides.
sample='.env .env.local .git/HEAD node_modules/pg/index.js dist/server.js coverage/lcov.info'
kept() {
  awk -v sample="$sample" 'function re(p,   out, c, i) { out = ""
      for (i = 1; i <= length(p); i++) { c = substr(p, i, 1)
        if (substr(p, i, 3) == "**/") { out = out "(.*/)?"; i += 2 }
        else if (substr(p, i, 2) == "**") { out = out ".*"; i++ }
        else if (c == "*") out = out "[^/]*"
        else if (c == "?") out = out "[^/]"
        else if (c ~ /[][]/) out = out c
        else if (c ~ /[.+(){}|$]/) out = out "[" c "]"
        else out = out c }
      return "^" out "(/.*)?$" }
    BEGIN { n = split(sample, path, " ") }
    { sub(/\r$/, ""); gsub(/^[ \t]+|[ \t]+$/, "") } /^#/ || $0 == "" { next }
    { back = sub(/^!/, ""); sub(/^\.?\//, ""); sub(/\/$/, ""); r = re($0)
      for (i = 1; i <= n; i++) if (path[i] ~ r) out[i] = !back }
    END { for (i = 1; i <= n; i++) if (!out[i]) print path[i] }' "$1"
}
open=
for f in $dockerfiles; do
  i=$f.dockerignore
  [ -f "$i" ] || i=.dockerignore
  if [ -f "$i" ]; then open=$open$(kept "$i")$'\n'; else open=$open$(tr ' ' '\n' <<<"$sample")$'\n'; fi
done
for group in secrets:^[.]env git:^[.]git/ deps:^node_modules/ 'build:^(dist|coverage)/'; do
  say "ignore-${group%%:*}" "$(grep -E "${group#*:}" <<<"$open" | sort -u | paste -sd ' ' - || true)"
done

# The service that the project builds, and how its server starts.
stop=
for f in $dockerfiles; do
  # The last ENTRYPOINT and CMD of the file, in whatever stage they are.
  start=$(instructions "$f" | awk '$1 == "ENTRYPOINT" { e = $0 } $1 == "CMD" { c = $0 } END { print e; print c }')
  script=$(grep -oE '[A-Za-z0-9_./-]+\.sh' <<<"$start" | head -n 1 || true)
  [ -z "$script" ] || script=$(files -name "$(basename "$script")" | head -n 1)
  if [ -n "$script" ] && ! grep -qE '^[[:space:]]*exec ' "$script"; then
    stop=$(add "$stop" "$script does not exec the server")
    continue
  fi
  init=1
  [ -n "$built" ] || init=0
  for s in $built; do grep -qxF "services.$s.init"$'\t'true <<<"$compose" || init=0; done
  if [ $init = 1 ] || grep -qE 'tini|dumb-init' <<<"$start" || grep -qE '^CMD (\[ *")?npm\b' <<<"$start" ||
    grep -rqE "['\"]SIGTERM['\"]" src; then continue; fi
  stop=$(add "$stop" "$f starts the server as PID 1, with no init and no handler")
done
say stop "$stop"

# The updater: each folder of a file needs an entry of its ecosystem.
bare=
if [ -z "$(files -name 'renovate.json*' -o -name '.renovaterc*')" ] && ! grep -q '"renovate"' package.json 2>/dev/null; then
  entries=$(for f in .github/dependabot.yml .github/dependabot.yaml; do [ ! -f "$f" ] || flat "$f"; done | awk -F '\t' '
    { i = $1; sub(/\].*/, "", i) } $1 ~ /\.package-ecosystem$/ { eco[i] = $2; next }
    $1 ~ /\.director(y|ies(\[[0-9]+\])?)$/ { gsub(/[][" \047]/, "", $2); m = split($2, d, ","); for (k = 1; k <= m; k++) dirs[i] = dirs[i] " " d[k] }
    END { for (i in eco) { m = split(dirs[i], d, " "); for (k = 1; k <= m; k++) print eco[i] "\t" d[k] } }')
  for f in $dockerfiles $composes; do
    eco=docker
    grep -qxF "$f" <<<"$composes" && eco=docker-compose
    dir=/$(dirname "$f") dir=${dir%/.} dir=${dir:-/} found=
    while IFS=$'\t' read -r e pattern; do
      case $pattern in /*) ;; *) pattern=/$pattern ;; esac
      case $pattern in *'**/*') pattern=${pattern%/\*} ;; esac # the first folder too
      # shellcheck disable=SC2053 # the directory of an entry is a glob
      if [ "$e" = "$eco" ] && { [[ $dir == ${pattern%/} ]] || [ "$pattern" = "$dir" ]; }; then found=1; fi
    done <<<"$entries"
    [ -n "$found" ] || bare=$(add "$bare" "no entry of $eco for $f")
  done
fi
say updater "$bare"
exit "$failed"
