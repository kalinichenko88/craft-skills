# 0015 A script stays fast on a large repository by fewer calls, in bash and awk

- Status: accepted
- Date: 2026-12-05

## Updates

- 2026-12-16 #610: Consequences, Bad. Was: "scripts that exist now break pattern 8 until their issues close: `invariants.sh` and `collect.sh` (#552), and `next.sh` (#553)".

## Context

On 2026-12-05 the person asked whether a rewrite of the scripts in Go or
Rust, with threads, would make them faster on a large repository. Each script
ran once on a clone of `kubernetes/kubernetes` (32,101 files, 15,277 code
files), on macOS with 14 cores, and the network scripts on this tracker:

- `invariants.sh`, with 8 checks: 16.3 s. It runs `git grep` over the whole
  tree 21 times, 16 of them in `listing()`. With `git grep --threads=4`:
  10.7 s. On `HEAD` and not on the working tree: 6.7 s.
- `measure.sh`: 4.4 s, of which `git` takes about 1.2 s, awk 1.3 s and
  `grep -Fxf` 0.5 s.
- `clones.sh`: 9.3 s, almost all of it in `jscpd`.
- `collect.sh filing` with 3 names: 8.9 s, of which 0.8 s is CPU time.
- `next.sh`: 9.5 s, of which 1.4 s is CPU time. It reads 12 bodies with one
  `gh issue view` each, one after another.

The time goes to `git`, `jscpd` and the network, and to the count of their
calls. bash and awk take a small part of it.

GitHub's REST best practices say, under *Avoid concurrent requests*: "To
avoid exceeding secondary rate limits, you should make requests serially
instead of concurrently." Its GraphQL rate limits page says to "avoid
concurrent requests". The GraphQL schema has a `files` field on a pull
request, and none on a comparison of two branches.

## Options considered

- Keep bash and awk, and cut the count of calls: one `git grep` over the
  tree, one GraphQL query for a batch of items. These are the causes that
  the measurement found.
- Run the calls to GitHub of a loop in parallel, with `&` and `wait`.
  GitHub asks for its requests one after another. A bare `wait` returns 0
  when a job failed, and a job loses its output unless it writes a file of
  its own.
- Rewrite the scripts in Go or Rust with threads. A compiled program still
  calls `git`, or reads the index and the ignore files itself. In
  `measure.sh` it would save about 2 s of 4.4 s. The plugin would need a
  binary for each platform, or a toolchain on each machine. ZCode installs
  the files of a plugin with no executable bit (pattern 4). The tests and
  I-1 to I-5 are written for bash and awk.
- No change. `invariants.sh` runs before each commit and in each review, so
  its 16 s on a large repository come back each time.

## Decision

We will keep the scripts in bash and awk, and make them fast by pattern 8 of
the architecture file: a loop does not call `git` or `gh` once for each item
when one call gives the data of all of them or of a batch, the calls to
GitHub go one after another, and a pull request that adds a call inside a
loop says why and gives the time before and after.

## Consequences

Good: no new language, no binary and no build step. Each fix stays inside
one script.

Bad: three scripts broke pattern 8 when it was written, and each needed a
fix: `invariants.sh` and `collect.sh` (#552), and `next.sh` (#553). A read that
no single call of GitHub gives, as the files of a comparison, stays one call
for each item.

## Invariants

None.

## Confirmation

Review only: no `Check:` line sees a call inside a loop.
