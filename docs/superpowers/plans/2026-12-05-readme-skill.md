# The readme skill Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add `craft:readme`, a skill that builds or fixes a repository's front on a call and before the review, with its records and its acceptance run on craft.

**Architecture:** A text-only module `skills/readme/` (`SKILL.md`, `README.md`, no script). One sentence in step 1 of *The rounds* of `skills/review-loop/SKILL.md` sends an edit of the front through it. ADR 0014 is rewritten so that a house choice with a source enters any skill; PDR 0019 records the product decision.

**Tech Stack:** Markdown skill text, `gh`, `make check` (bash, ShellCheck, the text size and rules tests).

**Spec:** `docs/superpowers/specs/2026-12-05-readme-skill-design.md` (issue #563).

## Global Constraints

- `skills/readme/SKILL.md`: target under 6,000 characters, cap 20,000, as `jq -Rs length` counts.
- Each change of the size of a text under `skills/` changes its line in `tests/text_size.txt` in the same commit (ADR 0010).
- This pull request does not edit `rules.md`.
- No text copied from the starters of `joelparkerhenderson/github-special-files-and-paths` (GPL-2.0) or from the Contributor Covenant (CC BY-SA 4.0).
- Skill text: English, short plain sentences, no capitals for emphasis, no heredoc (`make lint`), no rule for a guessed failure of the model: only the person's choices of the spec, facts of GitHub, and the steps.
- Commits: `type(scope): sentence`, at most 5 bullets, no `Co-Authored-By:`.
- `make check` runs after `git add`: its greps read tracked files only.
- Before the first edit of a file under `skills/`, read `.claude/rules/skill-text.md`.

## Review Focus

No eval comes with this skill (spec, *The approaches*), so these are read in the review of the text, and Task 5 runs the first on craft:

1. An existing README full of details that change with each feature (craft's): the plan moves them out and keeps the first screen to what, for whom, why and how to start.
2. A README in `.github/` or `docs/`, not the root: the skill takes the one that GitHub shows.
3. A monorepo or a repository with READMEs in subfolders, as `skills/<name>/README.md`: the skill does not touch them.
4. A private repository: no LICENSE unless asked; topics hold no detail from a private source, since they are public.
5. A new repository with no README: build mode makes the README, the description and the topics, and no other file unless a sign of *When a file is needed now* holds.

---

### Task 1: The skill text

**Files:**
- Create: `skills/readme/SKILL.md`
- Create: `skills/readme/README.md`
- Modify: `tests/text_size.txt` (a line for `skills/readme/SKILL.md`, in path order)
- Test: `tests/text_size_test.sh`, `tests/rules_test.sh`

**Interfaces:**
- Produces: the skill name `readme` (frontmatter `name: readme`) and the term "the front", which Task 2 uses in its sentence.

- [ ] **Step 1: Write `skills/readme/SKILL.md`**

Frontmatter `name: readme`, and a `description` that starts "Use when" and names: the call `craft:readme`; a new repository; a request to fix or check the README or CONTRIBUTING of a repository's front, its description or its topics, or to add badges or pictures to its README; a change that edits the front's README or CONTRIBUTING.

The body holds, in this order, from the spec sections named:
- *The front* — its definition, with the order in which GitHub picks the README (`.github/`, the root, `docs/`), and that a README in a subfolder is out of scope.
- *The job of each file* — the table of five rows, and the line on a private repository's visitor.
- *When a file is needed now* — the five signs as an ordered list, "the first that holds", then "Any other file: only on sign 1." Sign 2 sends the licence to `craft:product`, takes the text from `gh repo license view <spdx-id>` with the year and the holder filled in, and gives a private repository none unless the person asks; sign 3 as the spec words it.
- *The steps* — steps 1 to 6 on a call; a request about one part runs them for that part. The cycle mode: steps 2 and 4 only, for the passages that the change touches, with no plan and no question; the list of claims goes into the final report; a new description or new topics go into the final report as a proposal, with no `gh repo edit`. Its two rules: a touched passage out of its job is corrected in place and its move proposed; a new detail goes to its own file, or into the README with a proposal when the repository has no file for it.
- *Badges and pictures* — both on request, as the spec words them.
- Step 4 names the rule of `craft:writing` and its list of claims; step 5 names *Public repositories* of `craft:github`, with the GitHub quote on topics, and says that the description has the visibility of the repository.

- [ ] **Step 2: Run the size test to see it fail**

Run: `git add skills/readme/SKILL.md && bash tests/text_size_test.sh`
Expected: FAIL that names `skills/readme/SKILL.md` as a text with no recorded size.

- [ ] **Step 3: Record the size**

Run: `jq -Rs length skills/readme/SKILL.md`, and put `<that number> skills/readme/SKILL.md` into `tests/text_size.txt` in path order. Expected: the number is under 6,000; if not, cut the text, not the target.

- [ ] **Step 4: Write `skills/readme/README.md`**

The shape of `skills/writing/README.md`: a one-line lead, *When it starts*, *What you get*, *What it does not do* (the non-goals of the spec). Then *The choices and their sources*: each choice of the spec's *What the person decided* on one line, with its source "spec 2026-12-05, #563" (the fence of the rewritten ADR 0014).

- [ ] **Step 5: Run the checks**

Run: `git add skills/readme tests/text_size.txt && make check`
Expected: the last lines of each test print `<name>_test: ok`, and make exits 0.

- [ ] **Step 6: Commit**

```bash
git add skills/readme tests/text_size.txt docs/superpowers
git commit -m "feat(readme): add a skill that builds or fixes a repository's front"
```

The spec and this plan join this first commit.

### Task 2: The step before the review

**Files:**
- Modify: `skills/review-loop/SKILL.md:130-132` (step 1 of *The rounds*)
- Modify: `tests/text_size.txt` (the line of `skills/review-loop/SKILL.md`, 17776 now)
- Test: `tests/text_size_test.sh`; `tests/scenarios_text_eval.sh --changed` (calls the model)

**Interfaces:**
- Consumes: the name `craft:readme` and the term "the front" of Task 1.

- [ ] **Step 1: Add the sentence**

After "so that round 1 reads them." add: "When those docs are the README or the CONTRIBUTING of the repository's front, edit them through `craft:readme`."

- [ ] **Step 2: Run the size test to see it fail**

Run: `bash tests/text_size_test.sh`
Expected: FAIL on `skills/review-loop/SKILL.md`, 17776 recorded.

- [ ] **Step 3: Record the new size**

Run: `jq -Rs length skills/review-loop/SKILL.md`, and put the number on its line. Expected: under 20,000.

- [ ] **Step 4: Run the checks and the changed text rows**

Run: `git add -A && make check`, then `bash tests/scenarios_text_eval.sh --changed`.
Expected: make exits 0; the eval reports no LOST item. CI runs the same rows on the pull request (ADR 0007), so a LOST item found here costs less.

- [ ] **Step 5: Commit**

```bash
git commit -m "feat(review-loop): send an edit of the front's README or CONTRIBUTING through craft:readme"
```

### Task 3: The records

**Files:**
- Modify: `docs/adr/0014-house-choice-enters-with-no-threshold.md` (title, *Decision*, *Consequences*, *Confirmation*, a new `## Updates` section after the Status and Date lines)
- Create: `docs/pdr/0019-repository-front.md`
- Modify: `docs/PRODUCT.md:77` (a line for PDR 0019 after 0018)
- Modify: `docs/ARCHITECTURE.md:126` (a *Modules* row after `writing`), `:140-152` (*Direction in text*), `:356-357` (the index line of ADR 0014)
- Test: `make check` (`invariants.sh` reads `docs/ARCHITECTURE.md`)

- [ ] **Step 1: Rewrite ADR 0014 by *A changed ADR* of `craft:architecture`**

New title: "0014 A house choice of the person enters the text of a skill with no threshold, when it names its source". *Decision*: a house choice is a decision that the person makes in a spec, a PDR or an issue; it enters the text of any skill; each such choice has its source, and the skill's README lists the choices with their sources, or names a list that does, as `tests/go_conventions_rules.txt` with Q1 to Q7 of #522; the sources go in the README, not in `SKILL.md`. *Consequences*: add the risk that the reader of the decision named, a label by which any sentence skips step 1 of ADR 0009, and the fence as its answer. *Confirmation*: review only, plus the inventory of go-conventions as it is. One `## Updates` line for each changed section: `- 2026-12-05 #563: <section>. Was: "<the old words>".` *Options considered*: the old scope, a conventions skill only, with the reason it was dropped, as *A changed ADR* asks; it gets its `## Updates` line too.

- [ ] **Step 2: Write PDR 0019 by the template of `store.md` of `craft:product`**

Title: "0019 The readme skill builds a repository's front on a call and before the review, one file at a time when it is needed". Status `accepted`, Level `feature`, Date 2026-12-05. *Decision*, *Rests on* (69 README commits in 60 days, the 403-line CONTRIBUTING, the person writes a prompt each time), *Revisit when* (verbatim from the spec: "the author writes a prompt by hand to fix a README or a CONTRIBUTING that the skill made, in 2 of the next 5 repositories"), *Options considered* (the three approaches and the panel's verdict), and why a house choice is a decision, not a guess (`docs/PRODUCT.md:17-18`). *Links*: #563, ADR 0014, ADR 0009.

- [ ] **Step 3: Add the index lines and the module**

`docs/PRODUCT.md`: `- [0019 …](pdr/0019-repository-front.md) — accepted; revisit when: <the same words>`. `docs/ARCHITECTURE.md`: the row `| readme | skills/readme/ | text only |`; *Direction in text*: "review-loop names … go-conventions and readme", and a sentence "readme names writing, github and product."; the ADR 0014 index line takes the new title.

- [ ] **Step 4: Run the checks**

Run: `git add -A && make check`
Expected: exits 0.

- [ ] **Step 5: Commit**

```bash
git commit -m "docs(adr): let a house choice with a source enter any skill, and record the readme skill in PDR 0019"
```

### Task 4: The plugin's surfaces

**Files:**
- Modify: `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json:12`, `.codex-plugin/plugin.json` (the list in `description`: "writing, readme, typescript-conventions")
- Modify: `README.md` (one line in the list of skills, after `craft:writing`, by the rule of Task 1: a new detail is one line with a link to `skills/readme/README.md`)
- Test: `make check` (`make lint` validates the manifests)

- [ ] **Step 1: Edit the three descriptions the same way, and the README line**

The README line: "[`craft:readme`](skills/readme/README.md) — the front of a repository: a README that tells a visitor what it is and why to use it, a CONTRIBUTING with the steps, the licence, the description and the topics."

- [ ] **Step 2: Run the checks**

Run: `git add -A && make check`
Expected: exits 0.

- [ ] **Step 3: Commit**

```bash
git commit -m "feat(plugin): list the readme skill in the manifests and the README"
```

### Task 5: The acceptance run on craft

**Files:**
- Create (scratchpad only): a copy of the branch, a `gh` wrapper, the run's log and plan.

- [ ] **Step 1: Build the copy and the guard**

Clone the branch into a new folder under the session's scratchpad; `git remote set-url --push origin no-push`. Write a `gh` wrapper first on `PATH` that runs the real `gh` only for reads: `repo view|list|license|gitignore`, `issue|pr|release|label|run|workflow list|view|status|diff|checks`, `api` with no method other than GET, no field outside `graphql` and no `mutation`, and `auth|search|status`; it exits 1 with "write refused" for the rest. Check it: `gh repo edit --description x` prints "write refused".

- [ ] **Step 2: Run the skill to its plan**

From the copy: `claude -p --setting-sources project --plugin-dir <copy> --strict-mcp-config --disallowedTools ListAgents --output-format stream-json --verbose "/craft:readme Stop after the plan: write no file and run no gh write."` with the wrapper on `PATH`, and the log in the scratchpad.
Expected: the log shows the skill's plan for `README.md`, `CONTRIBUTING.md`, the description and the topics, and no `Write` or `Edit` call.

- [ ] **Step 3: Give the plan to the person**

The person judges it. Their verdict goes into the pull request description. A rule that the plan breaks is fixed in Task 1's text, and the run repeats once.

### Task 6: The follow-up issue

- [ ] **Step 1: File it through `craft:github`**

Title: "readme: rewrite craft's own README and CONTRIBUTING with craft:readme, and move the eval descriptions out of CONTRIBUTING". Body: the accepted plan of Task 5, and that `tests/eval_sessions_test.sh:24` reads and `.claude/rules/scenarios.md:20` cites `CONTRIBUTING.md`. `Related to #563.` Label `enhancement`.

### Finish

`craft:review-loop` on the branch: the skill text counts as a document (`documents.md`), and Codex reads it once. Then the pull request with `Closes #563`, the product report and the person's verdict of Task 5, and the merge question.
