# Steps 3, 5 and 6 of the debt map: the code, the instruction files and the tests

The step numbers, `<dir>`, `<skills>` and `<tree>` are those of `SKILL.md`,
next to this file.

## Step 3: code that is not necessary

A path as the scope is the area. With the whole tree, the areas are the three
folders with the highest score, and a folder scores as the highest of its
files in the table of step 1: one reader names about 20 cuts, however large
its area is. Send one reader for each area right after you make `<tree>`,
before step 2 reads the project's rules. In Claude Code, it is Codex, in the
background, as step 5 runs it, with this prompt:

```
Read <skills>/review-loop/simplify-lens.md and do what it says.
Scope: <the area, a path from the root of <tree>>
Tree: <tree>
You are one reviewer that another agent runs: start no skill, change no file, and file nothing.
```

When there is no `codex` command, when the run fails, as it does in ZCode, or
when its report has no last line `count: N`, send the prompt in an `Agent`
call with `model: "opus"`, and say so in the report. In Codex, do the job of
`simplify-lens.md` yourself. Read the code of each finding, and drop one that
the code does not bear out.

## Step 5: the instruction files

When the list of step 1 of `instructions-lens.md` is empty in `<tree>`, skip
this step and say so. Otherwise send two readers right after you make `<tree>`,
beside the reader of step 3: in one message, an `Agent` call with
`model: "fable"`, and Codex in the background from the root of `<tree>`. Both
get this prompt:

```
Read <dir>/instructions-lens.md and do what it says.
Tree: <tree>
You are one reviewer that another agent runs: start no skill, change no file, and file nothing.
```

For Codex, write the prompt to a new file with the Write tool, in the session's
scratchpad directory, or in a new folder from `mktemp -d` when there is none,
and give Codex the file. The prompt never goes into a shell command: text from
outside can hold a line that ends it.

```bash
bash <skills>/review-loop/scripts/time-limit.sh 1200 codex exec -s read-only --ephemeral -C <tree> - < <file>
```

When there is no `codex` command, `codex login status` fails, or the run fails,
go on with Fable alone, and say so in the report. In Codex, do the job of
`instructions-lens.md` yourself. A finding that both readers give counts once.
Read the two places of each finding, and drop one that they do not bear out.
With a scope, keep a finding only when one of its places is under the scope.
The findings that hold are one place.

## Step 6: the tests

While an issue of the tests is open, skip this step, and name that issue in the
report; this command prints it, with the label of *The label* in `SKILL.md`:

```bash
gh issue list --label "<label>" --limit 1000 --json number,body --jq '.[] | select(.body | test("## Where\\s+Tests\\.\\s")) | .number'
```

Else, the test files of the table of step 1, and the test files that check its
other files, in any folder, are grouped by folder. A test file checks a file
when its tests assert what the code of that file does, not when they only use
it to set up: search the test files of the tree for the file's name without its
extension and for its names that a test can call, and read each hit. A folder
scores the highest score of its test files and of the files whose tests it
holds; the three highest are the areas. With no test file, skip this step and
say so. Right after you make `<tree>`, send one `Agent` call with
`model: "opus"` for each area:

```
Read <dir>/suite-lens.md and do what it says.
Kinds: <skills>/review-loop/tests-lens.md
Tree: <tree>
Area: <the area's test files, paths from the root of <tree>>
You are one reviewer that another agent runs: start no skill, change no file, and file nothing.
```

Sonnet and Haiku missed the hollow tests (PDR 0023). In Codex, do the job of
`suite-lens.md` yourself. Read the lines of each finding, and drop one that the
code does not bear out. The findings that hold are one place.

## Their issues

The issue of the instruction files has the parts of *The issue* in `SKILL.md`.
Its `## Where` names the places of each finding, by path and heading, after its
first line and in place of the rows of `measure.sh`. Its `## The split` gives
the fix that the readers name for each finding, by step 4 of
`instructions-lens.md`. No fix of a repeat or a contradiction takes a rule from
a host, by the reads of each host in step 3 of that file. So the text stays in
a file that the host reads, or the root file of the host gets the line that
points to the architecture file, as `first-file.md` of `craft:architecture`
gives it. Its `## The order` names the files whose citations the fix corrects,
and puts each contradiction that a person must choose into a step of its own:
when the choice is architectural, that step writes an ADR through
`craft:architecture`.

The issue of the tests has those parts too. Its `## Where` names each area with
its test files, after its first line and in place of the rows of `measure.sh`.
Each finding names its test by its file and its name. Its `## The split` gives
the fix of each finding. Its `## The order` puts the hollow tests first, each
fix seen failing with the behaviour broken; before a redundant test goes, each
edit that breaks it must break the test that stays.
