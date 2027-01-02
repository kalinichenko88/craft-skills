# The spec of a feature

`SKILL.md` sends you here before the first edit of a feature: after its
report, and after the person's answer when the report asks a question. The
spec writes down what the conversation decided. Readers check it before
the build, and the person sees each call that you made.

## The spec

Write it to `docs/craft/specs/<YYYY-MM-DD>-<topic>.md`. Its size
follows the work: a line or two for each part for a change of a few files,
and for more, what a builder needs to plan the work with no question to the
person.

- **Problem:** the line of the block of *The start of a feature* in
  `craft:architecture`, and who has the problem.
- **Verdict:** the report, from its `**Verdict:**` line on, and the person's
  answer to it, when there is one. With no run, `do it`, and the line "nothing
  changed since <the day>" of *Who decided* in `SKILL.md`. A new session looks for that line (*The
  trace* in `SKILL.md`).
- **We decided:** each decision that the person made or agreed to.
- **I decided for you:** each call that you made, with its reason: a default
  that the person left to you, a value, a library, a limit.
- **Ways:** the ways to build it that you considered, the one taken, and why
  not the others.
- **Out:** what the feature does not do.
- **How we know it works:** the measure of the report, and the checks that
  show it.

## The readers

The prompt below gets the path of the spec and nothing more: a reader
that sees the conversation argues from it. The first of these that holds
decides who reads:

1. **In Codex:** there is no Fable subagent, and Codex does not read its
   own spec. Send one reader (ADR 0017):
   `claude -p --model fable --tools Read,Grep,Glob --strict-mcp-config --setting-sources user`,
   with the prompt file on its input, through `time-limit.sh 1200` as *The
   panel* runs Codex. The last flag stays: without it, `claude -p` runs the
   hooks of the project's `.claude/` with no question. With no `claude`
   command, or when it fails, the reader is
   `codex exec -s read-only --ephemeral` with a model of the setup that
   costs more than the session's. When that fails too, or the setup has no
   such model, read the spec yourself as the prompt says, and say so in your
   next message.

   **Wait for the reader, each time that you send one.** Each one runs
   through `time-limit.sh 1200`, also `codex exec` and a second read. The
   shell gives the command back while the reader still reads: ask for the
   rest of the output with `write_stdin` and no characters, until the
   command ends. Before that, write no plan and no code, also for a part
   that looks settled, as the answer can change it. End no message, and
   leave a slow reader to its time limit.
2. **Else:** send two readers in one message, with this prompt, as *The
   panel* in `SKILL.md` sends its readers, with its fallbacks, but with no
   web search: `codex exec`, with no `--search`.

```
You are a skilled engineer. You have the spec of a feature, and you must
plan its build. You cannot ask its author anything. Read <path>, and the
code that it names. Give only the questions that you must have answered to
plan the build well: the places where you would guess, and a wrong guess
would change what gets built. For each, give the question and what its
answer changes. The most important first. Skip what the spec leaves to
the builder, what you can decide yourself, and the wording. With no such
question, write "nothing important left".
```

When the spec records a decision that needs an ADR (`adrs.md` of
`craft:architecture`), send the second reader of step 8 of that skill, with
its brief and its model, in the same message. Its points go into the piles
below too: a point that step 8 gives to the person is the person's.

## After the readers

Put each point of the readers into one of three piles:

1. **Answered:** the conversation or the project answers it. Put the answer
   into the spec.
2. **A call:** a builder can decide it, and what the feature does stays the
   same. Decide it, and add it to **I decided for you**.
3. **The person's:** only the person can answer it, and the answer changes
   what gets built. Ask all of these in one message, the most important
   first, and wait. Put each answer into **We decided**. With no person, it
   goes into the spec as `open`, and the work goes on.

When the piles changed the spec, one reader that read it reads the
changed spec once more, with the same prompt.

Now the readers are done. Put this line under the title of the spec, as a new
session finds the spec and not this text:

```markdown
To go on with this build, read `build.md` of `craft:product`.
```

Then do not ask the person to approve the spec or to read it: the readers
did that. Give one short message with the path of the spec and its two
lists, **We decided** and **I decided for you**, and go on with the work in
the same turn. The message names no technology that the person left to you
(*Who chooses the technologies* in `craft:architecture`): the spec keeps
it. Commit the spec with the first commit of the feature.

The work goes on by `build.md`, next to this file: read it before the first
edit of the feature.
