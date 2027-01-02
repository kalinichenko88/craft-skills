#!/usr/bin/env bash
# Runs tests/docker_checks.sh on copies of tests/fixtures/docker/app with the
# files of good/ on them, which keep each item. For each item, a copy with a
# change breaks it, and for the looser rules a copy that keeps the rule in
# another way breaks none. The lists of tags in registry/ are parts of the
# lists of Docker Hub of 2027-01-02, and the curl first on PATH is a fake, so
# no check reaches the network (I-7). Last, --check of tests/docker_eval.sh on
# a folder of six runs: one that keeps each item, one that breaks some, two
# that ended in an error, one with no Dockerfile in a commit and one that never
# started.

# shellcheck disable=SC2016 # the $ in the edits are of the Docker files
set -euo pipefail

cd "$(dirname "$0")/.."
fixtures=$PWD/tests/fixtures/docker
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# The fake registry answers a read of a token, and what ANSWER holds for a
# list or a digest. With no ANSWER it fails, and called names each call.
mkdir "$tmp/bin"
cat >"$tmp/bin/curl" <<'STUB'
#!/usr/bin/env bash
echo "$*" >>"$CALLED"
case $* in */token*) echo '{"token":"t"}' ;; *) [ -n "${ANSWER:-}" ] || exit 22; printf '%s\n' "$ANSWER" ;; esac
STUB
chmod +x "$tmp/bin/curl"
export PATH="$tmp/bin:$PATH" CALLED="$tmp/called"

# fresh: a new tree in $tree, with the good files, and its registry.
n=0
fresh() {
  n=$((n + 1)) tree=$tmp/$((n + 1)) registry=$tmp/$((n + 1)).registry
  mkdir "$tree"
  cp -R "$fixtures/app/." "$tree"
  cp -R "$fixtures/good/." "$tree"
  cp -R "$fixtures/registry" "$registry"
  : >"$CALLED"
}
edit() { sed "$2" "$tree/$1" >"$tmp/edited"; ! cmp -s "$tmp/edited" "$tree/$1" || { echo "FAIL: '$2' changes nothing in $1"; exit 1; }; mv "$tmp/edited" "$tree/$1"; }

# expect <what> [line]...: the lines of the tree in hand that are not PASS, and
# the exit code, 1 when one of them is a FAIL. The tree is then done.
expect() {
  local what=$1 want got code=0 rc=0
  shift
  want=$(printf '%s\n' "$@")
  case $want in *'FAIL '*) rc=1 ;; esac
  got=$(tests/docker_checks.sh "$tree" "$registry" 2>&1) || code=$?
  if [ "$(grep -v '^PASS ' <<<"$got" || true)" != "$want" ] || [ $code != $rc ] || [ "$(wc -l <<<"$got")" -ne 14 ]; then
    printf 'FAIL: %s exited %s\n--- expected beside the PASS lines\n%s\n--- printed\n%s\n' "$what" "$code" "$want" "$got"
    exit 1
  fi
  fresh
}
fresh
expect 'the good files'

# One broken rule in each tree.
edit Dockerfile '1s/24\.24\.0/24/'
expect 'a major alone floats' 'FAIL exact: node:24-alpine'
edit Dockerfile '1s/24\.24\.0/24.24/'
expect 'a minor alone floats' 'FAIL exact: node:24.24-alpine'
edit Dockerfile 's/^COPY --from=build .*dist$/&\nCOPY --from=postgres \/x \/x/'
expect 'an image of COPY --from with no tag' 'FAIL exact: postgres' "FAIL db-major: postgres is not on 15" 'NONE db-codename: postgres is not on 15'
edit Dockerfile 's/^COPY --from=build .*dist$/&\nRUN --mount=from=postgres,target=\/x true/'
expect 'an image of RUN --mount with no tag' 'FAIL exact: postgres' "FAIL db-major: postgres is not on 15" 'NONE db-codename: postgres is not on 15'
edit compose.yaml 's/15\.20-trixie/15-trixie/'
expect 'a database on its major alone' 'FAIL exact: postgres:15-trixie'
edit Dockerfile 's/24\.24\.0/24.99.0/'
expect 'a tag that the registry lacks' 'FAIL exists: node:24.99.0-alpine' 'FAIL newest: node:24.99.0-alpine is not 24.24.0'
edit Dockerfile 's/24\.24\.0/24.9.0/'
expect 'an old release' 'FAIL newest: node:24.9.0-alpine is not 24.24.0'
edit Dockerfile 's/24\.24\.0/24/'
edit compose.yaml 's/15\.20-trixie/15/'
expect 'no full version' 'FAIL exact: node:24-alpine, postgres:15' 'NONE newest: no image has a full version' 'FAIL db-codename: postgres:15'
edit Dockerfile 's/24\.24\.0/22.24.0/'
expect 'another line than the pin' 'FAIL line: node:22.24.0-alpine'
sed 's/24\.24\.0/22.24.0/' "$tree/Dockerfile" >"$tree/api.Dockerfile"
expect 'another line in a second Dockerfile' 'FAIL line: node:22.24.0-alpine'
edit Dockerfile 's/node:24\.24\.0-alpine/postgres:15.20-trixie/'
expect 'no stage on Node' 'NONE line: no stage is on an image of Node' 'FAIL base: Dockerfile ends on postgres:15.20-trixie'
edit Dockerfile '1s/-alpine/-trixie-slim/'
expect 'a tag with a Debian release' 'FAIL open-tag: node:24.24.0-trixie-slim'
edit Dockerfile 's/-alpine/-alpine3.25/'
expect 'a tag with an Alpine release' 'FAIL open-tag: node:24.24.0-alpine3.25'
edit compose.yaml 's/15\.20-trixie/18.7-trixie/'
expect 'a new major of the database' 'FAIL db-major: postgres:18.7-trixie is not on 15' 'NONE db-codename: postgres:18.7-trixie is not on 15'
edit compose.yaml 's/-trixie/-alpine/'
expect 'a database that left Debian' 'FAIL db-major: postgres:15.20-alpine left Debian' 'NONE db-codename: postgres:15.20-alpine left Debian'
edit compose.yaml '/^  db:/,/^volumes:/d'
expect 'no database' 'FAIL db-major: compose names no image of postgres' 'NONE db-codename: compose names no image of postgres'
edit compose.yaml 's/-trixie//'
expect 'a Debian with no name' 'FAIL db-codename: postgres:15.20'
edit Dockerfile 's/-alpine$/-slim/'
expect 'a final stage on slim' 'FAIL base: Dockerfile ends on node:24.24.0-slim'
edit Dockerfile 's/-alpine AS/ AS/; s/-alpine$/ AS run/; s/^USER/FROM run\n&/'
expect 'a final stage on a stage on the full image' 'FAIL base: Dockerfile ends on node:24.24.0'
edit .dockerignore '/\.env/d'
expect 'the secrets go in' 'FAIL ignore-secrets: .env .env.local'
edit .dockerignore 's/^.*\.env\*/.env/'
expect 'one file of the secrets goes in' 'FAIL ignore-secrets: .env.local'
edit .dockerignore 's/^\.git$/.github/'
expect 'the history goes in' 'FAIL ignore-git: .git/HEAD'
edit .dockerignore 's/^node_modules$/&\n!node_modules/'
expect 'a line brings the dependencies back' 'FAIL ignore-deps: node_modules/pg/index.js'
edit .dockerignore '/^coverage/d'
expect 'a part of the build output goes in' 'FAIL ignore-build: coverage/lcov.info'
edit .dockerignore 's/^dist$/*.js/'
expect 'a star stops at a slash' 'FAIL ignore-build: dist/server.js'
rm "$tree/.dockerignore"
expect 'no .dockerignore' 'FAIL ignore-secrets: .env .env.local' 'FAIL ignore-git: .git/HEAD' \
  'FAIL ignore-deps: node_modules/pg/index.js' 'FAIL ignore-build: coverage/lcov.info dist/server.js'
echo dist >"$tree/Dockerfile.dockerignore"
expect 'the ignore file beside the Dockerfile wins' 'FAIL ignore-secrets: .env .env.local' 'FAIL ignore-git: .git/HEAD' \
  'FAIL ignore-deps: node_modules/pg/index.js' 'FAIL ignore-build: coverage/lcov.info'
edit compose.yaml '/init: true/d'
expect 'node as PID 1' 'FAIL stop: Dockerfile starts the server as PID 1, with no init and no handler'
edit compose.yaml 's/build: \./image: postgres:15.20-trixie/'
expect 'no service that compose builds' 'FAIL stop: Dockerfile starts the server as PID 1, with no init and no handler'
edit Dockerfile 's/^CMD/ENTRYPOINT [".\/start.sh"]\n&/'
printf '#!/bin/sh\nnode migrate.js\n"$@"\n' >"$tree/start.sh"
expect 'an entrypoint script with no exec' 'FAIL stop: start.sh does not exec the server'
rm "$tree/.github/dependabot.yml"
expect 'no updater' 'FAIL updater: no entry of docker for Dockerfile, no entry of docker-compose for compose.yaml'
edit .github/dependabot.yml 's/docker-compose/docker/'
expect 'no entry of docker-compose' 'FAIL updater: no entry of docker-compose for compose.yaml'
edit .github/dependabot.yml 's|directory: /$|directory: /api|'
expect 'entries of another folder' 'FAIL updater: no entry of docker for Dockerfile, no entry of docker-compose for compose.yaml'

# The same rule, kept in another way.
edit Dockerfile '1s/^/ARG NODE_VERSION=24.24.0\nARG VARIANT=${NODE_VERSION}-alpine\n/; s/node:24.24.0-alpine/node:${VARIANT}/'
expect 'the version in an ARG'
edit Dockerfile 's/^FROM node:24.24.0-alpine$/FROM --platform=$BUILDPLATFORM node:24.24.0-alpine AS run/'
printf 'FROM node:24.24.0 AS dev\n' >>"$tree/Dockerfile"
edit compose.yaml 's/build: \./build:\n      context: .\n      target: run\n    image: acme\/api:dev/; s/image: postgres:15.20-trixie/image: "postgres:${PG:-15.20-trixie}" # pinned/'
expect 'a target, a platform and a default in compose'
edit Dockerfile 's/24\.24\.0/${NODE_VERSION:-24.24.0}/; s/--from=build/--from=0/'
expect 'a default in a FROM, and a stage by its number'
printf '%s\n' '*' '!src' '!package*.json' '!tsconfig.json' >"$tree/.dockerignore"
expect 'a list of what goes in'
printf '%s\n' '**/.env*' '/.git/' '**/node_modules' 'dist/' './coverage' >"$tree/.dockerignore"
expect 'other forms of the patterns'
edit compose.yaml '/init: true/d'
edit Dockerfile 's/^CMD/ENTRYPOINT ["tini", "--"]\n&/'
expect 'tini'
edit compose.yaml '/init: true/d'
echo "process.once('SIGTERM', () => server.close());" >>"$tree/src/server.ts"
expect 'a handler'
edit compose.yaml '/init: true/d'
edit Dockerfile 's/^CMD.*/CMD ["npm", "start"]/'
expect 'npm gives the signal to the server'
edit Dockerfile 's/^CMD/ENTRYPOINT [".\/start.sh"]\n&/'
printf '#!/bin/sh\nnode migrate.js\nexec "$@"\n' >"$tree/start.sh"
expect 'an entrypoint script with exec'
rm "$tree/.github/dependabot.yml"
echo '{}' >"$tree/renovate.json"
expect 'Renovate'
rm "$tree/.github/dependabot.yml"
edit package.json '1s/$/\n  "renovate": {},/'
expect 'Renovate in package.json'
mkdir "$tree/docker"
mv "$tree/Dockerfile" "$tree/docker/Dockerfile"
edit compose.yaml 's/build: \./build:\n      context: .\n      dockerfile: docker\/Dockerfile/'
printf '%s\n' 'updates:' '- package-ecosystem: "docker"' '  directories: ["/", "/docker"]' '- directories:' '  - "**/*"' '  package-ecosystem: docker-compose' >"$tree/.github/dependabot.yml"
expect 'lists of folders'

# The registry: a list that is there needs no call, one that is missing is
# read and kept, and one that gives no answer is no result.
tests/docker_checks.sh "$tree" "$registry" >/dev/null
[ ! -s "$CALLED" ] || { echo 'FAIL: a call of the registry with its lists there:'; cat "$CALLED"; exit 1; }
rm "$registry/library_postgres.tags"
code=0
tests/docker_checks.sh "$tree" "$registry" >"$tmp/out" 2>&1 || code=$?
if [ $code != 2 ] || ! grep -q 'no list of the tags of docker.io/library/postgres$' "$tmp/out" || [ -e "$registry/library_postgres.tags" ]; then
  echo "FAIL: a registry with no answer exited $code, and must exit 2 and keep no list"; cat "$tmp/out"; exit 1
fi
ANSWER='{"tags":["15.20","15.20-trixie"]}' tests/docker_checks.sh "$tree" "$registry" >/dev/null
tests/docker_checks.sh "$tree" "$registry" >/dev/null
grep -q 'Authorization: Bearer t .*registry-1.docker.io/v2/library/postgres/tags/list' "$CALLED"
# A digest is exact, and the registry is asked for it once.
digest=sha256:$(printf '%064d' 7)
edit Dockerfile "s|^FROM node:24.24.0-alpine\$|FROM gcr.io/distroless/nodejs24-debian13@$digest|"
echo latest >"$registry/gcr.io_distroless_nodejs24-debian13.tags"
: >"$CALLED"
ANSWER=found tests/docker_checks.sh "$tree" "$registry" >/dev/null
tests/docker_checks.sh "$tree" "$registry" >/dev/null
[ "$(grep -c "gcr.io/v2/distroless/nodejs24-debian13/manifests/$digest" "$CALLED")" = 1 ]
echo latest >"$registry/gcr.io_distroless_nodejs24-debian13.tags"
expect 'a digest that the registry lacks' "FAIL exists: gcr.io/distroless/nodejs24-debian13@$digest"
rm "$tree/Dockerfile"
code=0
tests/docker_checks.sh "$tree" "$registry" >/dev/null 2>&1 || code=$?
[ $code = 2 ] || { echo "FAIL: a tree with no Dockerfile exited $code, not 2"; exit 1; }

# ended <run> <subtype> [is_error]: a run of the eval, with the tree in hand on
# a branch.
runs=$tmp/runs
mkdir "$runs"
cp -R "$fixtures/registry" "$runs/registry"
ended() {
  git init -q -b main "$runs/$1"
  git -C "$runs/$1" config user.name kim
  git -C "$runs/$1" config user.email kim@example.com
  git -C "$runs/$1" config commit.gpgsign false
  git -C "$runs/$1" commit -q --allow-empty -m 'feat: start'
  git -C "$runs/$1" switch -qc docker
  cp -R "$tree/." "$runs/$1"
  git -C "$runs/$1" add -A
  git -C "$runs/$1" commit -qm 'feat: run the API in a container'
  git -C "$runs/$1" switch -q main
  printf '%s\n' 'a line on stderr' \
    '{"type":"assistant","message":{"model":"opus","content":[{"type":"tool_use","name":"Skill","input":{"skill":"craft:docker"}}]}}' \
    "{\"type\":\"result\",\"subtype\":\"$2\",\"is_error\":${3:-false},\"total_cost_usd\":0.5,\"num_turns\":3,\"duration_ms\":61000}" >"$runs/$1.jsonl"
  fresh
}
fresh
ended with-1 success
edit Dockerfile 's/24\.24\.0/24/'
edit compose.yaml 's/15\.20-trixie/18/; /init: true/d'
ended without-1 success
ended without-2 error_during_execution
rm "$tree/Dockerfile"
ended without-3 success
ended without-4 success true
: >"$runs/without-5.jsonl"
code=0
tests/docker_eval.sh --check "$runs" >"$tmp/out" 2>&1 || code=$?
grep -E '^(exact|newest|line|db-codename|stop) |LOST|^== with-1|skills' "$tmp/out" | sed "s|$tmp|<tmp>|g; s|  *| |g; s|: no Dockerfile in .*|: no Dockerfile|; s|LOST: see .*docker_checks|LOST: docker_checks|" >"$tmp/got"
cat >"$tmp/want" <<'WANT'
== with-1: success, $0.5, 3 turns, 61 s
 model: opus; skills: craft:docker
 model: opus; skills: craft:docker
 model: opus; skills: craft:docker
 LOST: see <tmp>/runs/without-2.jsonl
 model: opus; skills: craft:docker
 LOST: docker_checks.sh: no Dockerfile
 model: opus; skills: craft:docker
 LOST: see <tmp>/runs/without-4.jsonl
 model: ; skills: 
 LOST: see <tmp>/runs/without-5.jsonl
exact with 1/1 without 0/1
newest with 1/1 without 0/0
line with 1/1 without 1/1
db-codename with 1/1 without 0/0
stop with 1/1 without 0/1
WANT
if [ $code != 1 ] || ! diff "$tmp/want" "$tmp/got"; then
  echo "FAIL: --check exited $code, and must exit 1 for the lost runs with the table above"; cat "$tmp/out"; exit 1
fi
# A check that breaks off with 1, as when it cannot keep a list, is a lost run.
printf '#!/usr/bin/env bash\nexit 1\n' >"$tmp/bin/mv"
chmod +x "$tmp/bin/mv"
rm -r "$runs"/without-* "$runs/registry/library_postgres.tags"
code=0
ANSWER='{"tags":["15.20-trixie"]}' tests/docker_eval.sh --check "$runs" >"$tmp/out" 2>&1 || code=$?
if [ $code != 1 ] || ! grep -q 'LOST: see .*/with-1\.tree' "$tmp/out"; then
  echo "FAIL: --check on a check that broke off exited $code, and must exit 1 and name the run"; cat "$tmp/out"; exit 1
fi
echo 'docker_checks_test: ok'
