# 0026 The plugin finds code that is not necessary with its own text, and simplifies each part that it builds

- Status: accepted
- Level: project
- Date: 2027-01-01

## Decision

We will look for code that is not necessary with a text of the plugin,
`skills/review-loop/simplify-lens.md`, at two moments: once on each branch that
changes code, except a proven move, before the walk and round 1 of
`craft:review-loop`, and over the scope of a debt map, in step 3 of
`craft:debt`. One reader does it: Codex, and where there is no Codex, Opus or
the model of a host that takes no other. No step of the plugin uses ponytail.

At the build of a feature, a Sonnet subagent simplifies the code of each part
once, right after its commit, by `skills/product/simplify.md`, and the change
goes into the same commit. No step runs the `/simplify` command of Claude
Code.

## Rests on

- On 2026-12-04 the person decided that the plugin finds over-engineering with
  its own text, as PDR 0017 decides for the review of defects. On 2027-01-01
  the person decided to write that text from nothing, to measure it on old
  pull requests of real projects, to drop ponytail completely, and to take the
  text of the simplification from a public prompt and not from `/simplify`.
- ponytail was optional, so a user without it got no such review: the two
  steps were skipped.
- Fable and Codex each wrote a text from the same brief, with no prompt of
  another project. The final text takes the parts of both that found most on
  four pull requests. The counts below are from 12 other pull requests of two
  private projects, in Go, TypeScript, React and Swift, each at its state
  before its own over-engineering step. One run of each reader. Fable and then
  Codex judged every cut against the code, with no name of its reader. A cut
  holds when both say so, and it is wrong when both say so.

  | Reader | Cuts that hold | Lines | Wrong | A run |
  | --- | --- | --- | --- | --- |
  | The text of the plugin, Codex | 52 | 482 | 0 | the limit of Codex |
  | The text of the plugin, Opus | 42 | 450 | 1 | $1.24 |
  | `ponytail-review` 4.8.4, Opus | 24 | 315 | 16 | $0.68 |
  | The text of the plugin, Sonnet | 24 | 151 | 4 | $0.46 |

  Codex is a reader and a judge there. By Fable alone, 56 cuts of Codex hold,
  58 of Opus, 32 of ponytail and 34 of Sonnet. Of the 12 cuts of ten lines or
  more, Codex named 8, Opus 8, ponytail 4 and Sonnet 2. Codex and Opus
  together named all 12, and 65 of the 70 cuts that hold.
- The same text over a scope: four folders of the same projects, of 6,000 to
  10,000 lines each, judged in the same way.

  | Reader | Cuts that hold | Lines | Wrong | A run |
  | --- | --- | --- | --- | --- |
  | The text of the plugin, Opus | 55 | 412 | 2 | $2.70 |
  | The text of the plugin, Codex | 52 | 474 | 2 | the limit of Codex |
  | The text of the plugin, Sonnet | 35 | 232 | 2 | $1.27 |
  | `ponytail-audit` 4.8.4, Opus | 27 | 243 | 6 | $1.85 |

  Of the 18 cuts of ten lines or more, Codex named 14, Opus 10, Sonnet 6 and
  ponytail 6.
- A scope that is not read whole: in one of these folders Codex had opened 14
  of the 74 files, and in one of the projects as a whole, 50,000 lines in 261
  files, about 85. With the sentence that asks it to name the files that it
  did not open, it opened all 74 and named 22 cuts and not 16, and in the
  whole project it opened 260 in 8 minutes and named 23 and not 18. In two
  folders of that project, with 16,000 lines, Codex named 38: a read of a
  folder finds more in it than a read of the whole. Opus named 29 in the
  whole, for $11.34.
- On a small public case with five planted cuts and three things that must
  stay, Opus and Codex each named 15 of 15 in three runs, and none of the
  three (`spare` in `tests/review_loop_reader_eval.sh`).
- The review of this change corrected the text after these counts, the
  condition on copies last. With the first corrections, Codex named 122 cuts
  with 796 lines on the same 12 pull requests, and 117 with 847 before them. No
  judge read the second set.
- Haiku named almost no cut that holds: 0 to 3 on the four pull requests where
  Opus named 5 to 14, with the same texts.
- The simplification of a part: ten units that two private projects really
  added, as a function, a component or a parser, each at its first commit. Two
  judges read every result with no name, and a result is better or worse when
  both say so.

  | Text and model | Better | Worse | Lines in all | A unit |
  | --- | --- | --- | --- | --- |
  | The text of the plugin, Sonnet | 5 | 0 | -4 | $0.18 |
  | The text of the plugin, Opus | 5 | 0 | -18 | $0.43 |
  | `simplify` of LegendApp/legend-skills, Opus | 2 | 1 | -53 | $0.42 |
  | `simplify` of LegendApp/legend-skills, Sonnet | 3 | 2 | -33 | $0.18 |
  | One sentence, "Simplify this one unit", Opus | 5 | 1 | -43 | $0.31 |
  | One sentence, "Simplify this one unit", Sonnet | 4 | 2 | -41 | $0.11 |

  The results that were worse deleted code that the next step of the work
  needed, or broke a lint rule of the project. The text of the plugin names
  both, and none of its 30 results, ten of them on Haiku, broke the lint. So
  the step makes small corrections, and the large cuts are the work of the
  review of the branch.

## Revisit when

On five branches in a row, the review for code that is not necessary gives no
cut that the branch takes; or on ten parts in a row, the simplification changes
nothing; or a smaller model names as many of the cuts that hold as Opus does.

## Options considered

- ponytail as an optional plugin, as before: fewer cuts that hold, more wrong
  ones, and no review for a user without it.
- Codex and Opus together on each branch: 65 cuts against 52, for $1.24 more
  on each branch and a second list to check.
- Sonnet as the one reader: as many cuts as ponytail for two thirds of its
  price, and 2 of the 12 large ones.
- The built-in `/simplify`: it runs only in Claude Code, its text has no open
  licence, and it applies its changes with no check of each one.
- No simplification of a part, and only the review of the branch: the cheapest
  way. The person wanted a check of each part after it is written.

## Links

#531, #282, #58, PDR 0017, ADR 0013, ADR 0014,
`skills/review-loop/simplify-lens.md`, `skills/product/simplify.md`,
[`THIRD-PARTY-NOTICES.md`](../../THIRD-PARTY-NOTICES.md)
