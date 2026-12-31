# 0006 Each SKILL.md stays within the 20,000 characters that a compaction keeps

- Status: accepted
- Date: 2026-11-09

## Updates

- 2026-11-11 #284: Consequences, Good. Was: "The debt list holds two files, review-loop (#283) and architecture (#284), and neither can grow".
- 2026-11-11 #284: Consequences, Bad. Was: "each sentence added to review-loop or architecture needs a cut in the same file until its split".
- 2026-11-15 #412: Consequences, Bad. Was: "The files beside `SKILL.md` and the text of a whole flow have no cap (#280)".
- 2026-11-15 #412: Consequences, Bad. Was: "The files beside `SKILL.md` and the text of a whole flow have no cap yet (#412)".
- 2026-11-18 #283: Consequences, Good. Was: "The debt list holds review-loop (#283), which cannot grow; architecture left it with its split (#284)".
- 2026-11-18 #283: Consequences, Bad. Was: "each sentence added to review-loop needs a cut in the same file until its split".
- 2026-11-24 #485: Status. Was: "accepted, narrowed by 0009".
- 2026-11-24 #485: Decision. Added the sentence on the recorded size of each file, from ADR 0009, and the old choice under *Options considered*.
- 2026-11-24 #485: Consequences, Bad. Was: "each such file has a recorded size".
- 2026-11-24 #485: Confirmation. Was: "`tests/rules_test.sh`, beside the cap on the two parts of `rules.md`".
- 2026-12-30 #664: Confirmation. Was: "beside the cap on the two parts of `rules.md`".
- 2026-12-30 #645: Decision. Was: "A file over the cap is on a debt list in the check, with its size and its debt issue: it must not grow past that size, and it leaves the list when it is within the cap."
- 2026-12-30 #645: Decision. Was: "Each file also has its size on a line of the record of ADR 0009: a pull request that changes the size, a cut too, changes that line (ADR 0010)."
- 2026-12-30 #645: Options considered. Was: "from the host's cut: two files go on a debt list", "four files go on the list", "a debt list with sizes does not fit a recipe line" and "The cap alone, with a file under it free to grow up to it: dropped by ADR 0009, as a growth under the cap shows in no line of a diff."
- 2026-12-30 #645: Consequences, Good. Was: "The debt list is empty: architecture left it with its split (#284), and review-loop with its own (#283)."
- 2026-12-30 #645: Consequences, Bad. Was: "each such file, and each `SKILL.md`, has a recorded size, which a change of the file changes in the same pull request, and a flow is a recorded list of its files (ADR 0009, ADR 0010)."
- 2026-12-30 #645: Confirmation. Was: "and `tests/text_size_test.sh` for the record of sizes".
- 2026-12-31 #643: Options considered. Was: "Lines, as I-8 caps a code file" and "`invariants.sh` has 286 of its 330 lines".

## Context

The text of the skills is the product (`docs/ARCHITECTURE.md`), and nothing
limited its size. On 2026-11-09 the nine `SKILL.md` files had from 8,291 to
33,562 characters (#275).

When Claude Code compacts a conversation, it attaches the last load of each
skill again, "keeping the first 5,000 tokens of each", 25,000 tokens in all
([skills docs](https://code.claude.com/docs/en/skills), *Skill content
lifecycle*). These tokens are not the model's: Claude Code 2.1.321 counts 4
characters a token. So it keeps the first 20,000 characters of a skill, and
cuts the rest with the note "truncated for compaction; use Read on the skill
path if you need the full text". In the local transcripts of one computer,
counted on 2026-11-09, every copy of architecture (18 of 18) attached after a
compaction ends at 20,000 characters with that note, and so do 26 of 35
copies of review-loop. Every copy of the other seven skills is whole, github
up to 17,754 characters. The model's own cost is about 3 characters a token
on Opus 5.5: 22,233 characters of architecture took about 7,400 tokens.

The rest of a cut skill is lost to the agent: its steps run only if the
agent reads the file again. Codex was not measured.

## Options considered

- 20,000 characters on each `SKILL.md`, from the host's cut. The number has
  a reason that a reader can check again.
- 15,000 characters, from 5,000 model tokens at 3 characters a token: four
  files were past it on 2026-11-09, github among them, which #10 split by
  moment already.
  The host does not cut at 15,000, so the reason is cost, not the loss of
  text.
- Lines: the context and the cut depend on the characters, not on the lines.
- A `chars` check kind in `invariants.sh`: bash, git and awk count bytes or
  characters by locale, and I-2 forbids `jq` there; and the `.md` files are
  data to the checks.
- Real tokens from the API: a test that calls the network breaks I-7.
- A line in the `lint` target of the `Makefile`: the debt list of 2026-11-09,
  with a size for each file on it, did not fit a recipe line.
- The cap with a debt list, which let a file over it stay at its size until
  its split: the decision from 2026-11-09 to 2026-12-30. Two files were on
  it, review-loop until #283 and architecture until #284. Dropped by the
  person as empty (#645).
- The cap with a recorded size for each file under it: the decision from
  2026-11-15 to 2026-12-30. Dropped by ADR 0010 (#645).

## Decision

We will cap each `skills/*/SKILL.md` at 20,000 characters, as `jq -Rs
length` counts them. The whole file counts: its front matter, which the load
leaves out, pays for the header and the arguments that the load adds. A file
over the cap fails the check, so the change that brings it there cuts it or
splits it. A split follows the github skill:
`SKILL.md` keeps the trigger, the table of moments with its *Read first*
column, and the steps that each run takes.

## Consequences

Good: the cap has a number that the host sets, and a test fails before a
skill loses its end in a compaction.

Bad: each sentence added to a `SKILL.md` at the cap needs a cut or a move in
the same change. The files beside `SKILL.md` and the text of a whole flow
have no cap. The number moves when Claude Code changes its budget or its
count of a token.

## Invariants

None: no `Check:` line sees a `.md` file.

## Confirmation

`tests/rules_test.sh`, beside the cap on `rules.md`. `/sessions` counts the
compactions after each load of a skill.
