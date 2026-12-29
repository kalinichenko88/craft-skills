# 0018 A script of the plugin runs on bash 3.2 and calls no jq, so a user has no install step for it

- Status: accepted
- Date: 2026-12-30

## Context

I-2 and I-3 of `docs/ARCHITECTURE.md` hold two limits: no script in
`skills/` or `hooks/` calls `jq`, and bash code runs on bash 3.2. No ADR gave
their reason (#664). ADR 0015 keeps the scripts in bash and awk, but argues
only from speed.

The limits have a cost. An audit of 2026-12-28 estimates about 100 lines of
workarounds for bash 3.2 and of their tests.

## Options considered

- Bash 3.2 and no `jq`: the workarounds stay, and a user installs nothing for
  them.
- Require bash 4 or later: the workarounds go. The system bash of macOS is
  3.2, so each user on macOS gets an install step. Declined by the
  person on 2026-12-29.
- Allow `jq` in the scripts of the plugin: an install step on each system
  that has no `jq`. Declined by the person on 2026-12-29.

## Decision

We will keep the scripts of the plugin on bash 3.2 with no `jq`, as I-2 and
I-3 say. A user of the plugin installs nothing for its required steps beside
the host, `git` and `gh`. An optional step may need more, as the copies in
the debt map need `npx` or `bunx`: *Dependencies* in the README lists it.

## Consequences

Good: the scripts run with the bash that macOS has. A filter over the answer
of GitHub needs no program beside `gh`, which has its own `--jq`.

Bad: the workarounds stay, and each new script keeps the limits. A hook
escapes JSON by hand. An author who knows a later bash finds a form that I-3
forbids only when `make check` fails.

## Invariants

None added or amended. This ADR gives the reason for I-2 and I-3.

## Confirmation

The `Check:` lines of I-2 and I-3, which `make check` runs.
