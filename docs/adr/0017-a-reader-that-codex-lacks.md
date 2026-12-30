# 0017 In Codex, the reader of a spec is Claude Code through `claude -p`, or a model of the setup that costs more

- Status: accepted
- Date: 2026-12-20

## Updates

- 2026-12-29 #646: Consequences, Bad. Was: "No run in Codex has checked the step yet".
- 2026-12-29 #646: Confirmation. Was: "Review only, until a run in Codex reads the output of the hooks there (#477)".
- 2026-12-29 #620: Decision. Was: "We will send, in Codex, one reader of a design of `design.md`: `claude -p --model fable --tools Read,Grep,Glob --strict-mcp-config`, with the prompt file on its input, through `time-limit.sh 1200`."
- 2026-12-29 #620: Confirmation. Was: "On 2026-12-29 the reader answered in three of four runs (#646)."
- 2026-12-30 #682: Title, Context, Options considered, Decision, Consequences. Was: "design" for the document and "design.md" for its side file. Only the name changed.
- 2026-12-30 #675: Options considered, Decision. They had nothing on the wait for the reader, or on the time limit of `codex exec`.
- 2026-12-30 #675: Consequences, Bad. Was: "In both runs of the case `long` of 2026-12-29, the session wrote code while the reader still read the spec, and in one of them its message ended before the answer."
- 2026-12-30 #675: Confirmation. Was: "the item "a reader reads the spec before the code" looks for the call of the reader, not for its answer", and "No run in Codex has used the call with it yet: #478 does."

## Context

The spec step of `skills/product/spec.md` (#472) sends readers that did
not write the spec and do not see the conversation. In Claude Code they
are a Fable subagent and Codex. Codex has no subagent with a model, so
*Three hosts* in `docs/ARCHITECTURE.md` had Codex do each such step itself.
For this step, that is the same model that wrote the spec. On 2026-12-18
the person decided that in Codex a reader from another harness at hand reads
the spec, as Claude Code through `claude -p`, or a more expensive model of
the setup that runs.

## Options considered

- `claude -p` with Fable, read-only tools, no MCP server and no settings of
  the project, then `codex exec` with a model that costs more, then the
  session itself: chosen, by the person's decision. The settings of the
  project went out in the security review of #620.
- The same call with the settings of the project: `-p` asks no trust
  question, and the `SessionStart` hooks of a test repository ran. Dropped on
  2026-12-29.
- The same call with only the hooks off, by `disableAllHooks`: the command of
  `apiKeyHelper` in the settings of a test repository still ran. Dropped on
  2026-12-29.
- The session reads the spec itself, as Codex does each other step that
  needs a subagent: the model that wrote the spec reads it.
- `codex exec` with a model that costs more, and no `claude -p`: no reader
  from another vendor.
- No reader in Codex: the spec goes to the build unread.
- One reader, with no rule on the wait for it: the session built while the
  reader still read, in 7 of 7 runs of the case `long`. Dropped on
  2026-12-30 (#675).

## Decision

We will send, in Codex, one reader of a spec of `spec.md`:
`claude -p --model fable --tools Read,Grep,Glob --strict-mcp-config
--setting-sources user`, with the prompt file on its input, through
`time-limit.sh 1200`. The last flag keeps out the settings of the project:
`-p` asks no trust question, so a repository with a hook in its `.claude/`
would run a command on the person's machine. With no `claude` command, or when
it fails, the reader is `codex exec` with a model of the setup that costs
more than the session's, through the same limit; when that fails too, or the
setup has no such model, the session reads the spec itself. The session waits
for the reader: while it reads, no plan, no code and no end of a message. Each
other step that Codex cannot do as Claude Code does, Codex still does itself,
unless an ADR names it.

## Consequences

Good: in Codex too, a model that did not write the spec reads it, and with
Claude Code, one from another vendor.

Bad: with no settings of the project, the reader does not follow its
`permissions.deny` rules, its own API address or its `CLAUDE.md`: it can read
a file that they forbid, it uses the person's own login, and it can ask what
`CLAUDE.md` answers. The reader spends the person's Claude subscription from
a Codex session. The sandbox of Codex can fail the call, as one with no network,
and then the fallbacks run. The wait costs the time of the reader, some
minutes for a large spec. With no sentence on it, the session wrote code
while the reader still read in 7 of 7 runs of the case `long` of 2026-12-29
and 2026-12-30, and in 3 of them no answer came.

## Invariants

None.

## Confirmation

`tests/flows_eval.sh --codex`, the cases `feature` and `long`: the item "a
reader reads the spec before the code" looks for the call of the reader, and
the item "the plan and the code wait for the reader" for its end. On
2026-12-29 the reader answered in three of four runs (#646), with the call that
had no `--setting-sources user`. On 2026-12-30, 6 of 8 calls with it answered:
one session ended before the answer, and one stopped its reader. With the
sentence on the wait, on the same day, 12 of 12 calls answered, and no code came
before an answer: 5 of 5 runs of `long` and 2 of 2 of `feature`.
