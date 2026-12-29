# 0015 The scripts stay in bash 3.2 and awk, with no install step, and stay fast by fewer calls

- Status: accepted
- Date: 2026-12-05

## Updates

- 2026-12-16 #610: Consequences, Bad. Was: "scripts that exist now break pattern 8 until their issues close: `invariants.sh` and `collect.sh` (#552), and `next.sh` (#553)".
- 2026-12-30 #664: Title. Was: "A script stays fast on a large repository by fewer calls, in bash and awk".
- 2026-12-30 #664: Decision. Was: "We will keep the scripts in bash and awk, and make them fast by pattern 8 of the architecture file". Added the reason for I-2 and I-3, with its options and its cost; the decision of the person of 2026-12-29.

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

No ADR gave the reason for I-2, no `jq` in a script of the plugin, and I-3,
bash 3.2. An audit of 2026-12-28 asked for it: by its estimate, bash 4 or
later removes about 100 lines of workarounds.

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
- Require bash 4 or later: about 100 lines less, by that estimate, and an
  install step for each user on macOS, whose system bash is 3.2. Declined by
  the person on 2026-12-29 (#664).
- Allow `jq` in the scripts of the plugin: an install step where the system
  has none. Declined by the person on 2026-12-29 (#664).

## Decision

We will keep the scripts of the plugin in bash 3.2 and awk, with no `jq`
(I-2, I-3): a user of the plugin installs nothing beside the host and `gh`,
and bash 3.2 is the system bash of macOS. We will make them fast by pattern 8
of the architecture file: a loop does not call `git` or `gh` once for each item
when one call gives the data of all of them or of a batch, the calls to
GitHub go one after another, and a pull request that adds a call inside a
loop says why and gives the time before and after.

## Consequences

Good: no install step, no new language, no binary and no build step. Each fix
stays inside one script.

Bad: the scripts keep the workarounds for bash 3.2. Three scripts broke
pattern 8 when it was written, and each needed a fix: `invariants.sh` and
`collect.sh` (#552), and `next.sh` (#553). A read that no single call of
GitHub gives, as the files of a comparison, stays one call for each item.

## Invariants

None. I-2 and I-3 stay as they are, and this ADR gives their reason.

## Confirmation

Review only: no `Check:` line sees a call inside a loop.
