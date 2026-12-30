# 0004 rules.md reaches the session in one hook output

- Status: accepted
- Date: 2026-11-06

## Updates

- 2026-11-11 #343: Consequences, Good. Was: "part 1 has 5,416 and part 2 has 4,585 of 10,000 characters".
- 2026-11-11 #343: Consequences, Good. Was: "Each part is far under the Codex limit of about 2,500 tokens: about 1,300 and 1,100".
- 2026-11-15 #414: Consequences, Bad. Was: "Each session and each subagent pays for each rule added".
- 2026-11-21 #258: Consequences, Bad. Was: "`hooks/hooks.json` changes, so the release is major and Codex users trust the hooks again".
- 2026-12-30 #664: Title. Was: "rules.md reaches the session in two hook outputs".
- 2026-12-30 #664: Decision. Was: "We will keep `rules.md` one file and give it in two parts." The person chose one output. The whole text of the old decision is at `a861cfa`.
- 2026-12-30 #664: Context, Options considered, Consequences, Invariants, Confirmation. Rewritten for the new decision. The old choice is an option now, with the reason that it was dropped.

## Context

`rules.md` is the base prompt. `hooks/rules.sh` gives it as an
`additionalContext` on SessionStart and SubagentStart. Claude Code caps one
such string at 10,000 characters. Over the cap, it saves the text to a file,
shows a preview of 2,000 characters, and does not ask the model to read the
file. The cap is per string: with two hooks on one event, each has its own.
Codex limits each hook-output message to about 2,500 tokens by default.

On 2026-11-06 `rules.md` had 9,941 characters, and #253 needed one more
sentence. So the hook gave the file in two outputs. ADR 0011 then took each
story and each procedure out of the file. On 2026-12-30 it has about 5,000
characters, half of the cap, and the reason for two outputs is gone.

## Options considered

- One file, one hook output: `rules.md` stays under the cap as a whole.
- One file, two hook outputs, split at a marker line: the choice of
  2026-11-06. Dropped on 2026-12-30 (#664): the text needs one. The split
  cost a second entry for each event in `hooks/hooks.json`, a marker line, a
  second heading and their checks. A host gives no order for two hooks of
  one event: in two runs of Claude Code 2.1.319, part 2 came first. So no
  text could point across the marker with "above" or "below".
- Two files: 88 mentions of `rules.md` in 26 files needed a check on
  2026-11-06.
- Move the general habits into skills: a habit that must hold in each turn
  then fires only when a description matches.
- Shorten in place, as PR #163 did: it frees a few hundred characters, and
  the cap comes back after one or two rules.

## Decision

We will give `rules.md` in one hook output: `hooks/hooks.json` runs
`rules.sh <event>` once for SessionStart and once for SubagentStart, and the
output holds the whole file. `rules.md` stays at most 10,000 characters. When
it comes near the cap, ADR 0011 says first what leaves the file. A second
output comes back only when the rules that must stay do not fit.

## Consequences

Good: one entry for each event, and the model reads the rules in the order of
the file.

Bad: `hooks/hooks.json` changes, and Codex users trust the hooks again, as
after each update. The room is 10,000 characters for the whole file, not for
each half. Each session and each subagent, but an `Explore` subagent of
Claude Code (PDR 0012), pays for each rule. The test counts characters, not
tokens: at 4.2 characters a token, 10,000 characters are about 2,380 tokens,
near the Codex limit.

## Invariants

None. The *Size* concern of `docs/ARCHITECTURE.md` names the file.

## Confirmation

`tests/rules_test.sh`: for each event, the output stays at most 10,000
characters and equals `rules.md` but for its last newline, and
`hooks/hooks.json` runs `rules.sh` once with that event.
