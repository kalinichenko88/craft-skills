# A change to documents, or to the text of a skill or a prompt

*The rounds* and *The findings* are sections of `SKILL.md`, next to this file.
`readers.md`, also next to it, gives each review its prompt.

A change to documents only takes no code review: the review of the text reads
the text that the range changes, with no limit on its report. The change gets
one round, as *A change to documents only* says.

When the text of a skill or a prompt comes with code, each range of the
rounds and the last pass goes to one review or to both, by what it changes.
The code review, at the level of the code alone, reads each range that
changes anything but that text. The agent does not act on its findings in
that text, and does not count them. The review of the text reads each range
that changes that text, or code that the text names, as a script or a flag.
It reviews the text the range changes and the text that names the code it
changes, as for a change to documents only. A round confirms no defect when
neither review does. Other documents next to code stay with the code review
alone.

## A change to documents only

A change to documents only gets one round:

1. **One round.** The review of the text reads the whole branch, as step 1 of
   *The rounds* says. When the range touches the architecture file or an
   ADR, or at a `whole` review (*Someone else's pull request* in `SKILL.md`)
   in a project with an architecture file or ADRs, the review of the
   architecture runs beside it. The fixes of their confirmed findings and
   their nits are one commit. No round reads that commit, except as
   *A review of the architecture* in `SKILL.md` says, and no last pass
   follows.
2. **One read by Codex**, when the branch changes the text of a skill or a
   prompt, or the spec of a feature, as
   `docs/craft/specs/*.md`. In Claude Code, run it once, when the rounds
   end, so Codex reads their fixes in place: after round 1
   and its fix commit, when there is one. When the person asked for more
   rounds before then, run it after the last of them. A Codex read that has
   run does not run again:

   ```bash
   bash <dir>/scripts/codex-review.sh --docs <base>
   ```

   `<base>`, where it runs and its exits are as in `codex.md`. Its findings go
   through *The findings*. Its fixes are one commit, and no round reads it.
   Other documents, as a README or a note in `docs/`, get no Codex read. In
   Codex, there is no Codex read.
3. **No security review.**
4. **A person's review comments** go through *The findings*. Their fixes are
   one commit, and no round reads it.

When the person asks for more, as more rounds, a last pass or a security
review, that step and the rounds on its fixes run as the sections of
`SKILL.md` and `readers.md` say.
