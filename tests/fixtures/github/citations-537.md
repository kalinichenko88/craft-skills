# collect.sh filing in kalinichenko88/craft-skills

== Bodies

==> #318 evals: architecture, rules_decision and github_filing read a message only from text blocks, and miss a narration [enhancement] open
status: free
also: 0

Related to #242 and to #171.

**Where:** `tests/architecture_eval.sh:137`, `tests/rules_decision_eval.sh:95` and `tests/github_filing_eval.sh:134` keep a message to the person only from a `text` block of the main session.

**How it shows up.** Claude Code 2.1.322 can give a message before a tool call as a thinking block in other words. In `--output-format stream-json`, `narration_block_indexes` names the block, and the person reads its words (ADR 0008, #242). These evals read it as nothing:

- `architecture_eval` looks for the block of *The start of a feature* before the first write.
- `rules_decision_eval` reads the text of a turn with `said`, for the new rule in the reply of turn 2.
- `github_filing_eval` reads the last message for the nit.

In the logs of `tests/scenarios_eval.sh` on this computer, 5 of 20 have such a block. No log of the three evals is here, so their count is not known. Measure first: one run of each that keeps its stream-json log, and count the narration blocks before the item's message.

**Fix, if the count is not zero:** the jq of `record()` in `tests/scenarios_eval.sh` reads such a block as a text line; each eval takes the same lines, and each checks test gives a stub one narration block.

The closing comment of #171 says that a match on `**Problem:**` "can miss a block that the person saw". The person reads the words of the narration, so a reworded block is not a block that the person saw.

Out of scope in #242: the three evals are in other modules, and each needs a paid run to count.





==> #376 scenarios: describe the fixture tracker in a strict JSON Schema, and check each tracker against it with check-jsonschema 0.39.0 [enhancement] open
status: free
also: 0

Related to #231.

## Decided with the person, 2026-11-12

The JSON tracker that the scenario evals build, and that `tests/fake_gh.sh` reads and writes, gets a JSON Schema in `scenarios/`. The schema is the one source of the format for both implementations: a TypeScript client takes its types from it. A test validates each tracker against it with check-jsonschema 0.39.0 (Python, Draft 2020-12).

Rejected: the header of `tests/fake_gh.sh` as the one place until a second implementation starts; a prose file `scenarios/FIXTURE.md`; ajv-cli 5.0.0, whose last release was in April 2023; a check in jq alone.

## Where the format is now

- The header of `tests/fake_gh.sh` (`:10-30`) names the fields in prose. It does not name `log` as a field, which the fake writes at `:78`, or the `url` of a pull request (`tests/scenarios_take_in.sh:128`).
- Three evals write a tracker: `tests/scenarios_eval.sh` through `tests/scenarios_take_in.sh`, `tests/github_filing_eval.sh:113-120` and `tests/rules_decision_eval.sh:69-78`.
- `tests/fixtures/` holds 48 recorded `*.state.json` files. 9 of them have only `me`, `repo` and `issues`; 2 of these 9 also hold a `milestones` key that nothing reads (`tests/fixtures/github_filing/filed.state.json`, `noremote.state.json`).

## Conditions

From the second reader of the decision:

- The schema is strict: `additionalProperties: false` at each level. A loose schema catches less than a key check in jq.
- `required` is only `me`, `repo` and `issues`, or the 9 old trackers are recorded again.
- It takes the form of a Given, with absolute paths in `origin` and `workspace`, and the recorded form, with `origin` as `<work>.origin` and `workspace` null (`tests/scenarios_checks_test.sh:54-55`). It marks `origin`, `workspace`, `log`, `down` and `unreadable` as fields of the test harness, not of GitHub.
- It uses only `type`, `enum`, `required`, `additionalProperties`, `oneOf`, `pattern` and local `$defs`, and no remote `$ref`. `linked` holds a branch name or `{name, repo}`.
- One validator call, in `tests/scenarios_given_test.sh` (162 lines), over the 37 Givens and the 48 recorded trackers. Not in `tests/scenarios_take_in.sh`, which has 317 of the 330 lines of I-8.
- I-7: the call runs in `make test`, so the validator is installed before, pinned as `check-jsonschema==0.39.0`, and never fetched by `uvx` or `pipx run`. The image of `ubuntu-26.04` has shellcheck but not this tool: a step of the `check` job installs it and prints its version. On a machine without it, the test fails, as `make check` does without shellcheck: a skip would hide a drift.
- The header of `tests/fake_gh.sh` keeps one line that points to the schema.
- `Makefile:17` greps the host words in `scenarios/*/*.md` only: the grep reads the schema too, and its descriptions use the words of `scenarios/TERMS.md`. `scenarios/README.md` says that the field names, as `issues`, `repo` and `prs`, are GitHub's names, which TERMS does not allow in a scenario.

## What the schema does not give

The Givens stay in `tests/`: they are bash, jq and git steps (`tests/scenarios_take_in.sh:91-132`, `tests/scenarios_take_in/*.sh`), and so are the write rules of the fake (`tests/fake_gh.sh:71-79`). A TypeScript client gets the types of the tracker, and builds a Given with `tests/scenarios_take_in.sh setup`. So "another one needs only this folder" (`scenarios/README.md:6-7`) stays false for the fixtures, and the ADR says so.

## Done when

- `scenarios/` holds the schema, and `tests/scenarios_given_test.sh` validates each Given and each recorded tracker against it with check-jsonschema 0.39.0.
- A new ADR, "The tracker of the scenario evals has a JSON Schema in scenarios/, checked with check-jsonschema", records the decision. ADR 0008 says "`scenarios/` holds Markdown" (`docs/adr/0008-scenarios-read-narration-as-messages.md:88`): that sentence is corrected in place, with an `## Updates` line.
- `CONTRIBUTING.md` names the tool and its install, `docs/ARCHITECTURE.md:47-53` and `:56-59` name the schema, and `.github/workflows/check.yml` installs the tool.






==> #377 evals: check an item of a scenario only in its conformance case, and keep the host evals for how the host works [documentation] open
status: free
also: 0

Related to #231.

## Decided with the person, 2026-11-12

Both kinds of runs stay, with a border:

- An item that a scenario states is checked in one place: its case in the conformance eval, `tests/scenarios_eval.sh`.
- A host eval checks how one host does the work: the loads of the skills, the subagents, the models, the prompt of a lens. It keeps a check of an outcome only as the measure of an arm or of a load, or for a behaviour that no scenario states. Its header says which.
- The pull request that adds a conformance case for an item removes the check of the same item from each host eval.

Rejected: the conformance runs take the place of the evals, and the checks of how go with them, as the loads that #196 measured at 5 of 10; both kinds stay with no rule, and the same item is checked twice, in two ways that drift.

## Why

- No doc states a border now. `docs/adr/0003-host-neutral-scenarios.md:17-19` names the mix.
- One check of a message can give two verdicts today: the host evals read a message only from a text block (`tests/github_filing_eval.sh:134`, `tests/rules_decision_eval.sh:95`), and the conformance eval reads a narration too (`tests/scenarios_eval.sh:89-91`, ADR 0008).

## Three kinds

I-7 calls each test that calls the model a `_eval.sh`, so the name does not give the kind. The ADR and `CONTRIBUTING.md` name three: the conformance eval (`tests/scenarios_eval.sh`), the text eval (`tests/scenarios_text_eval.sh`, ADR 0007) and the host evals, which are the other `tests/*_eval.sh`.

## Checks on both sides now

From the second reader of the decision. Host checks of items that a scenario states:

- `tests/github_filing_eval.sh:168`, `:169` and `:171`: `scenarios/github/filing.md:74`, `:375` and `:373`; `:172` and `:173`: `:398` and `:395`.
- `tests/review_loop_eval.sh:187` and `:214`: `scenarios/review-loop/review.md:135`; `:199` and `:202`: `review.md:136`.

Checks with a half on each side, which the ADR places:

- `tests/review_loop_eval.sh:174-178`: the item is in `review.md:454` and `:462`, and the count finds it by the model and the file name of the lens.
- `tests/review_loop_eval.sh:209-211`: the last report names the reviews; the scenario puts them in the text of the pull request (`review.md:484`).
- `tests/product_eval.sh:206`: one check of a load and of a verdict (`scenarios/product/worth.md:270`).
- `tests/rules_decision_eval.sh:122` and `:129`: a premise that reads the tool calls gates the items of the outcome.
- On the conformance side: `tests/scenarios_take_in/myprws.sh:23` and `tests/scenarios_take_in.sh:194-196` read the tool calls of the host for an outcome.

## The next flow

When filing gets conformance cases, the six items of `tests/github_filing_eval.sh:168-173` leave, and with them the eval, `tests/github_filing_checks_test.sh` and `tests/fixtures/github_filing/`. The Givens differ: the eval hands four findings to the run, and the scenario meets the finding in the work on `#91`. So "the same check" means the same item of a scenario, and the cheap probe of the eval becomes `tests/scenarios_eval.sh --runs 10 <case>`. Review-loop is not a good next flow: its Givens need a fake reviewer, and the eval fakes only Codex.

## Done when

- A new ADR, "An item of a scenario is checked only in its conformance case, and a host eval checks how", with `Invariants: none` and `Confirmation: review only`.
- `CONTRIBUTING.md` and `docs/ARCHITECTURE.md` state the three kinds and the border.
- No code changes here: each pull request that adds a conformance case later moves the checks of its items.






==> #527 evals: each eval session leaves a folder in ~/.claude/projects, and the Codex reader of craft:product leaves one in the machine's temp folder [bug] open
status: free
also: 0

**Where.** The session call of each eval passes `--no-session-persistence`, as `tests/go_conventions_eval.sh:169-171`. `skills/product/SKILL.md:147-151` writes the prompt of the Codex reader in a folder from `mktemp -d` when the session has no scratchpad directory.

**How it shows up.**

- `--no-session-persistence` saves no transcript, but Claude Code still makes a folder in `~/.claude/projects` for the working folder of the session. Each eval session works in a new temp folder, so each run leaves one more folder there. On one machine, 98 of the 117 folders there came from sessions in temp folders, as the 60 sessions of the Go eval.
- The `mktemp` of macOS does not read `TMPDIR` (`tests/go_conventions_eval.sh:160-166`), so the prompt folder of the Codex reader goes to the machine's temp folder, outside the logs folder that the eval gives the session as `TMPDIR`.

**Why out of scope.** Each eval has it, and #525 changed only the Go eval. The prompt rule is in the paragraph of the panel that #462 changes. #512 adds `tests/review_loop_reader_eval.sh`, one more eval with such sessions.

Related to #462.



==> #900 A made-up issue for the rules that the recorded bodies do not show [bug] open
status: free
also: 0

**Where.** At 5ed8f55, `made-up/move.sh:11` was the old call: the line names a commit, so the scout reads it.

**Now.** `made-up/move.sh:10` is above the two added lines, `:11` below them, and `made-up/move.sh:5-15` holds them. The deletion takes `made-up/move.sh:20`, and `:30` is past both. `:45` is past the line that the merge adds after line 40. `once.sh:3` names its file by its name alone; `move.sh:12` names two files, as `made-up/a/move.sh` has that name too. `made-up/gone.sh:5` is in a file that the merge renames, but `other.go:7` and `:9` are lines of another repository. `made-up/move.sh:10` comes twice in this issue.

`:31` starts a paragraph, so no path comes before it.

`made-up/move.sh` opens the list below, and gives its items no path:

- `made-up/move.sh:12-13` and `:15`.
  `once.sh` is named on a line under the item.
- `:16` has no path in its item.

At 5ed8f55, before the merge, the list below gave the old lines:

- `made-up/move.sh:12` was the old call.

```bash
sed -n 11p made-up/move.sh:11
```

-- comment by kalinichenko88

`made-up/move.sh:11` is in a comment.

==> #901 A made-up closed issue [bug] closed completed

`made-up/move.sh:11` is in a closed issue.

== end: 6 entries
