# 0020 craft supports three hosts: Claude Code, Codex and ZCode

- Status: accepted
- Level: project
- Date: 2026-12-06

## Updates

- 2026-12-08 #550: Rests on. Was: "#547, fixed in #573, and #548, #549 and #550, open".
- 2026-12-08 #549: Rests on. Was: "and #548 and #549, open".
- 2026-12-08 #548: Rests on. Was: "and #548, open".

## Decision

We will support three hosts: Claude Code, Codex and ZCode. The documents
call ZCode a supported host, and the README gives its install and update
steps. `docs/PRODUCT.md`, *The hosts*, names each open gap of ZCode on
GLM-5.4 with its issue. A host with no built-in reviewer reviews with the
lens files of the plugin (PDR 0017, ADR 0013), so this decision needs no
new ADR.

## Rests on

- One user asked for craft in ZCode: the project of that user allows no
  other agent (`docs/research/2026-11-16-zcode-third-host.md`, its first
  paragraph).
- Stage 4 of *The plan* in the same file says to measure before the word
  "supported". On 2026-12-05, #542 ran two whole tasks, from the take-in to
  the merge, in ZCode on GLM-5.4 and in Claude Code on Opus, each with craft
  2.9.0 (PR #551). In ZCode, the readers with a lens file named each known
  defect. The runs gave four gaps: #547, fixed in #573; #550, which 1 of
  10 later runs repeated, closed by step 1 of ADR 0009; #549, fixed in
  `rules.md` and measured on GLM-5.4 through `claude -p`; and #548, which 0
  of 10 later runs through `claude -p` repeated, closed by step 1 of ADR 0009.
  The person took these runs as the measure of stage 4. The
  scenarios of `scenarios/`, which stage 4 names, did not run on a GLM
  model, and rows 12 and 15 of *Measurements to make* have no result: #574
  runs an eval on GLM-5.4.
- ZCode installs craft from this repository as it is, through
  `.claude-plugin/` (row 1 of *Measurements to make*), runs each hook with
  `bash` (#463), and updates at a release (PDR 0015).
- Where ZCode has no step of its own, craft has another way: no
  `SubagentStart`, so a hook sends each subagent but `Explore` to
  `rules.md` (ADR 0012); no review command, so the lens files review (PDR
  0017); and a ZCode session runs no Codex, so the code of a project goes
  to no other model provider (#547).
- In ZCode, a task took 3.4 to 9.1 times the time of Claude Code and 2.3 to
  4.1 times its input tokens. One run of each task does not tell the host,
  the model and the work apart.
- The person decided on 2026-12-06, with the measure of #542 (#482).

## Revisit when

A whole task in ZCode merges a known defect that the same task in Claude
Code fixes, twice after #548, #549 and #550 close; or a release of ZCode
stops reading `.claude-plugin/` or the hooks of a Claude Code plugin.

## Options considered

- Three hosts, ZCode supported now, with its open gaps named in
  `docs/PRODUCT.md`: chosen by the person.
- "Works, not measured" for ZCode: the words that both product readers gave
  on 2026-11-16 until a measure. The measure of #542 came on 2026-12-05.
- Two hosts, and no word of ZCode in the README: a ZCode user finds no line
  on how to install craft (#482).

## Links

#482, #542, PR #551, #547, #548, #549, #550, #463, #464, #465, M7 · The
skills work in ZCode, ADR 0012, ADR 0013, PDR 0015, PDR 0017,
`docs/research/2026-11-16-zcode-third-host.md`
