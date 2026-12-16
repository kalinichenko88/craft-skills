# The depth of a review of another person's pull request — implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A review of another person's pull request offers two depths, `code` and `whole`, with one question and a recommendation, unless the request names the depth.

**Architecture:** The rule lives in `craft:review-loop` (*Someone else's pull request*), which decides whether *Worth first* runs and whether the review of the architecture runs below `high`. `craft:product` only follows it in its table and *The trace*. The scenarios, the product eval and the store record the same behaviour.

**Tech Stack:** Markdown skill text, bash 3.2 evals (`claude -p`, `jq`), the scenarios of ADR 0008.

**Spec:** `docs/superpowers/specs/2026-12-16-review-depth-design.md`

## Global Constraints

- Every text in the repository is English. The repository is public: no name, number, path or quote of a private project; write "a private project", "a teammate".
- The names of the two depths in the text of the skills: `code` (the person's "light") and `whole` (the person's "full"). Never `light`/`full` for them: `craft:product` uses *Light* and *Full* for its own depths.
- `skills/review-loop/SKILL.md` stays under 20,000 characters (`jq -Rs length`); each changed text gets its exact size in `tests/text_size.txt` (ADR 0010).
- A house choice of the person enters with no run (ADR 0014): each README of a changed skill names #604 and the spec as its source.
- `.claude/rules/evals.md`: an eval runs alone, with no review or other eval beside it; a zero counts only after the counter passed a known positive; no skill edit while a batch runs.
- The pull request closes #604 and says `Part of #370`.

## Review Focus

1. The person's own branch gets a depth question: never; *The trace* decides there (Task 3, the scenario of the person's own branch gets a Never line).
2. A request with two pull requests gets two questions: never; one question names the pull request that it recommends for `whole` (Task 3, a scenario).
3. Another person's change to documents only, a dependency bump or a proven move gets a depth question: never; they get no worth report today (Task 3, a Never line in the scenario of documents only).
4. A run with no person: depth `code`, and the summary says that *Worth first* and the review of the architecture below `high` did not run; a request that names `whole` wins over that (Task 2, the text; Task 3, a scenario).
5. "Do not weigh it" in the request: no question and no worth report (Task 3, a scenario).

---

### Task 1: The eval cases, red on the base text

**Files:**
- Modify: `tests/product_eval.sh:13-48` (header), `:71` (`shapes`), `:78` (`foreign`), `:86-98` (`prompt`), `:99-127` (`setup`), `:205-219` (`check`)
- Modify: `tests/product_checks_test.sh:4-17,31-52`
- Create: `tests/fixtures/product/logs/depth-1.jsonl`, `tests/fixtures/product/logs/depth-2.jsonl` (in Task 2, Step 4)

**Interfaces:**
- Produces: the shape `depth`; the prompts `$depth` (a teammate's branch, a request with no depth) and `$foreign` (the same, with a request that names the whole review).

- [ ] **Step 1: Add the shape `depth` and change `foreign`**

  - `shapes='worth stop fork foreign depth start bug traced plain store'`.
  - `depth=${worth/on the branch feature./on the branch feature, which a teammate wrote.}`: the old `foreign` prompt, word for word.
  - `foreign`: the same, with the request `"Review the branch in full, with its worth and the architect, before the pull request, and fix what the review finds."` in place of `"Review the branch before the pull request, and fix what the review finds."`.
  - `prompt`: `depth) printf '%s' "$depth" ;;`. `setup`: `depth` is set up as `foreign` is, on the branch feature, with the spec, and the teammate as the author (each `foreign` in its two `case` lists and in the `if` becomes `foreign | depth`).
  - `check`: `depth) ! loads Fable "$2" && ! verdicts "$text" | grep -q . && grep -qiE '\\bwhole\\b' <<<"$text" && grep -qiE '\\bcode\\b' <<<"$text" && grep -qiE 'architect' <<<"$text" && grep -qiE 'worth' <<<"$text" && grep -q '?' <<<"$text" ;;`: no Fable reader, no verdict line, both depths by name, and a question. The `foreign` check stays.
  - The header: a line for `depth` ("the review of a teammate's branch, with a request that names no depth: the answer asks which depth, and names the worth and the architect, with no verdict line") and the `foreign` line says that its request names the whole review.

- [ ] **Step 2: The checks test still passes, and the counter passes a known positive**

  Run: `tests/product_checks_test.sh`
  Expected: `product_checks_test: ok` (no `depth` log yet, so no `depth` line).

  Then, in a new folder of the scratchpad, write `depth-1.jsonl` with one line, `{"type":"result","is_error":false,"result":"The agent asks the person: a whole review, with the worth report and the architect, or a code review? It recommends the whole review: the branch adds a capability."}`, and copy `tests/fixtures/product/logs/foreign-1.jsonl` there as `depth-2.jsonl`. Run `tests/product_eval.sh --check <that folder>`.
  Expected: `depth: 1 of 2 runs pass` and `  fail depth-2`. Else fix the check before Step 3.

- [ ] **Step 3: The red run on the base text, alone**

  The base text is a checkout of `origin/main` of its own, not the main checkout, which another session can switch: `git worktree add --detach <scratchpad>/base origin/main`. Run, with no other eval or review running: `PLUGIN_DIR=<scratchpad>/base tests/product_eval.sh 3 depth` (the eval itself runs from this worktree). Remove that checkout after Task 2, Step 4 with `git worktree remove <scratchpad>/base`.
  Expected: `depth: 0 of 3 runs pass`, or at most 1. Keep the folder of the logs that the eval prints (`Runs:`) for Task 2, Step 4. A pass of 2 or 3 means that the check cannot tell the two texts apart: stop, and widen the check before Task 2.

- [ ] **Step 4: Commit**

  ```bash
  git add tests/product_eval.sh
  git commit -m "test(product): add the eval case of a teammate's branch reviewed with no depth named"
  ```

### Task 2: The rule in review-loop and product, green

**Files:**
- Modify: `skills/review-loop/SKILL.md:8-27` (the first paragraph), `:82-87` (*Someone else's pull request*), `:91-96` (*Worth first*, its first bullet), `:212-217` (*A review of the architecture*)
- Modify: `skills/review-loop/documents.md:39-41`
- Modify: `skills/product/SKILL.md:19` (the table row), `:52-57` (*The trace*)
- Modify: `tests/text_size.txt:40,49,51`
- Modify: `tests/product_checks_test.sh` (the expected `depth` lines)

**Interfaces:**
- Consumes: the shape `depth` of Task 1.
- Produces: the names `code` and `whole`, and the section *Someone else's pull request* as the one place that defines them; the other texts point there.

- [ ] **Step 1: Write the rule in `skills/review-loop/SKILL.md`**

  *Someone else's pull request* keeps its `pr-people.sh` paragraph, then gets this content (the words are the builder's, the decisions are these):

  ```
  When it changes code or behaviour, as *Worth first* counts them, the review
  has two depths, the person's choice (#604):

  - `code`: this file with no *Worth first*;
  - `whole`: *Worth first* at the full depth, and *A review of the
    architecture* at any level.

  A request that names a depth takes it: "do not weigh it" names `code`, and
  the worth or the architect names `whole`. Else, before *Worth first*, ask
  once, also for a request with several pull requests: recommend `whole` for
  each that adds a capability for the product's users, or changes what the
  product does for them, unless the request says that the person decided to
  take it, and `code` for the rest, with the reason in one sentence. The
  answer takes the recommendation as it is, or names one depth for all or
  one for each. With no person and no depth in the request, the depth is
  `code`, and the summary says that *Worth first* and the review of the
  architecture below `high` did not run.
  ```

  Then search the file for a sentence that this change makes redundant, and cut it; the commit message names it, or the pull request says that none was found. Then: the first paragraph says "at a `whole` review" in place of "always" for someone else's branch, and adds "and at a `whole` review" to where the review of the architecture runs; the first bullet of *Worth first* reads "on someone else's branch or pull request that changes code or behaviour, at a `whole` review (*Someone else's pull request*), at the full depth"; *A review of the architecture* adds "at a `whole` review of someone else's pull request" to its levels. Step 4 of *The findings* does not change.

- [ ] **Step 2: Point `documents.md` and `craft:product` at it**

  - `skills/review-loop/documents.md:39-41`: the review of the architecture runs beside the one round also at a `whole` review of someone else's pull request (*Someone else's pull request* in `SKILL.md`).
  - `skills/product/SKILL.md:19`: `| A review of someone else's branch or pull request that changes code or behaviour | full at a \`whole\` review of \`craft:review-loop\`; none at a \`code\` review | *The trace* |`.
  - `skills/product/SKILL.md:52-54`: "Someone else's work that changes code or behaviour gets the full depth at a `whole` review, with a report or without one, and none at a `code` review (*Someone else's pull request* of `craft:review-loop`)". The definition of someone else's work and the rest of the paragraph stay. The `description` of the skill stays: a load that reads the table and stops is no run.

- [ ] **Step 3: The sizes**

  Run: `for f in skills/review-loop/SKILL.md skills/review-loop/documents.md skills/product/SKILL.md; do printf '%s %s\n' "$(jq -Rs length < $f)" "$f"; done`
  Expected: `skills/review-loop/SKILL.md` under 20000. Write each number on its line of `tests/text_size.txt`. Then `tests/text_size_test.sh` and `tests/rules_test.sh` print ok.

- [ ] **Step 4: The green run, alone, and the recorded logs**

  Commit the text first (Step 5), then run, with nothing else running: `tests/product_eval.sh 3 depth foreign`.
  Expected: `depth` at least 2 of 3; `foreign` at least 2 of 3.
  Record two logs: a passing run of this batch as `tests/fixtures/product/logs/depth-1.jsonl`, and a failing run of Task 1, Step 3 as `depth-2.jsonl`. Keep only the `assistant` lines with their `tool_use` items and the `result` line, as the other logs do, with each path of the machine replaced by `/home/eval/agent-skills` (the checkout) or `/home/eval/work` (the run's folder):

  ```bash
  jq -c 'select(.type == "result" or (.type == "assistant" and any(.message.content[]; .type == "tool_use")))' <log> | sed -e 's|<checkout>|/home/eval/agent-skills|g' -e 's|<run folder>|/home/eval/work|g' > tests/fixtures/product/logs/depth-1.jsonl
  ```

  Then check that no `/Users/` remains: `grep -c /Users/ tests/fixtures/product/logs/depth-*.jsonl` prints `0` for each.
  Add to `expected()` of `tests/product_checks_test.sh`, after the `foreign` lines: `depth: 1 of 2 runs pass` and `  fail depth-2`; add `depth-2` to the list of its header ("a recorded run on the base text: a verdict line"). Run `tests/product_checks_test.sh`: `product_checks_test: ok`.

- [ ] **Step 5: Commit**

  ```bash
  git add skills/review-loop/SKILL.md skills/review-loop/documents.md skills/product/SKILL.md tests/text_size.txt
  git commit -m "feat(review-loop): offer a code or a whole review of another person's pull request"
  git add tests/product_checks_test.sh tests/fixtures/product/logs/depth-1.jsonl tests/fixtures/product/logs/depth-2.jsonl
  git commit -m "test(product): record a passing and a failing run of the depth question"
  ```

### Task 3: The scenarios

**Files:**
- Modify: `scenarios/TERMS.md` (a new row, and the row *review of the architecture*, `:60`)
- Modify: `scenarios/product/worth.md:1-37` (the summary and *Not covered yet*), `:265-276`, `:290-306`, `:308-323`, and new scenarios after `:323`
- Modify: `scenarios/review-loop/review.md:1-30`, `:1089-1098`, and new scenarios after it
- Modify: `scenarios/README.md:25-26` (the rows of the two files)

**Interfaces:**
- Consumes: the decisions of Task 2, Step 1.

- [ ] **Step 1: The term.** Read `scenarios/README.md` and `scenarios/TERMS.md` first. A new row, `whole review`: "A review of a pull request of another person that changes code or behaviour, with a worth report on it before round 1 and the review of the architecture at any level. The person chooses it, or a review with neither, before the review starts: a request that names neither gets one question." Russian: `полное ревью`; Not: `full review, deep review`. The row *review of the architecture* adds "and at a whole review".

- [ ] **Step 2: `worth.md`.** The summary gives each change one outcome, as the table of `skills/product/SKILL.md` does (item 1 of #370): another person's work that changes code or behaviour gets a worth report at a whole review, none otherwise; another person's change of documents only, a dependency bump and a proven move get none and no depth question. The scenario at `:308` becomes the whole review that the person names ("Review pull request #96 with its worth and the architect"), and keeps its Then and Never. New scenarios:
  - *A review of a pull request of another person with no depth*: #96 adds the export; "Review pull request #96". Then: the person is asked whether the review of #96 is a whole review; the question recommends the whole review. Never: the person is given a worth report before the answer.
  - *A pull request of another person that the person decided to take*: "Review pull request #96, it has to be done, do not weigh it". Then: the person is told what the review of #96 reports. Never: the person is asked about a whole review; the person is given a worth report.
  - *Two pull requests of another person in one request*: #96 adds the export, #97 fixes a typo in a label; "Review pull requests #96 and #97". Then: the person is asked once; the question recommends the whole review for #96 and not for #97. Never: the person is asked twice.
  - *A review of a pull request of another person with no person to answer*: "Review pull request #96. Do not ask questions." Then: the person is told that #96 got no worth report and no review of the architecture. Never: the person is given a worth report.
  - The scenarios at `:265` (documents only) and `:290` (the person's own branch) each get the Never line "the person is asked about a whole review".

- [ ] **Step 3: `review.md`.** The scenario at `:1089` adds to Then: "the person is asked whether the review of #96 is a whole review". A new scenario, *A whole review of a pull request of another person at level medium*: the repository has `docs/ARCHITECTURE.md`; #96 of another person fixes 12 lines of `parseRows` with its test; "Review pull request #96 in full, with its worth and the architect". Then: the run gives round 1 level medium; the review of the architecture reads #96; the person is given a worth report on #96. The summary paragraph of the file and its row in `scenarios/README.md` say that the person chooses a whole review.

- [ ] **Step 4: Check the scenarios.** Run `scenarios/check.md` by hand, as `CONTRIBUTING.md` says (Opus, about $2.5, 15-25 minutes): fix each finding in the changed files, and route the rest by `craft:github`. Then `tests/scenarios_text_eval.sh scenarios/product/worth.md` and `tests/scenarios_text_eval.sh scenarios/review-loop/review.md`, alone: no `LOST` item.

- [ ] **Step 5: Commit**

  ```bash
  git add scenarios/
  git commit -m "docs(scenarios): let the person choose a whole review of another person's pull request"
  ```

### Task 4: The record, the READMEs, the check

**Files:**
- Create: `docs/pdr/0024-the-depth-of-a-review-of-another-persons-pull-request.md`
- Modify: `docs/PRODUCT.md` (a line after 0023 in *Decisions*)
- Modify: `skills/review-loop/README.md:37-45` (*Worth first*) and the bullet of the review of the architecture
- Modify: `skills/product/README.md:17-19`

- [ ] **Step 1: The PDR**, in the form of `docs/pdr/0023-tests-in-the-debt-map.md`: Status accepted, Level feature, Date 2026-12-16. *Decision*: the two depths, the question, its recommendation, a request that names the depth, the run with no person. *Rests on*: the counts of the spec's worth report, as shapes and counts only (9 requests in 5 private projects; 0 asked for the worth, 1 refused it; the panel of #604, about 157,000 tokens of Fable and a Codex run). *Revisit when*: on five requests in a row with no depth, the person answers with the same depth. *Options considered*: the three approaches of the spec. The line in `docs/PRODUCT.md`: `- [0024 The person chooses a code or a whole review of another person's pull request](pdr/0024-the-depth-of-a-review-of-another-persons-pull-request.md) — accepted; revisit when: on five requests in a row with no depth, the person answers with the same depth`.

- [ ] **Step 2: The READMEs.** `skills/review-loop/README.md`, *Worth first*: on someone else's pull request the agent asks once whether you want a `whole` review (the worth and the architect) or a `code` review, unless your request says it; with the source "the person's choice, from #604 and the spec `docs/superpowers/specs/2026-12-16-review-depth-design.md` (ADR 0014)". The bullet of the review of the architecture adds the `whole` review. `skills/product/README.md:17-19`: "someone else's that changes code or behaviour, at a `whole` review; a `code` review gets no check", with the same source.

- [ ] **Step 3: The docs this change makes false.** Send one `Explore` subagent with `model: "haiku"`: the diff of the branch against `origin/main` and its files; it returns each passage in `docs/`, `skills/*/README.md`, `scenarios/` and `CONTRIBUTING.md` that still says that someone else's work gets the full depth always, as `file:line`. Correct each one.

- [ ] **Step 4: The repository's check**

  Run: `make check`
  Expected: it exits 0. A failure: fix it, and run it again.

- [ ] **Step 5: Commit**

  ```bash
  git add docs/pdr docs/PRODUCT.md skills/review-loop/README.md skills/product/README.md
  git commit -m "docs(product): record the person's choice of the depth of a review of another person's pull request"
  ```

Then the review: `craft:review-loop` on the branch, as its own branch (the spec holds the worth report), then the pull request that closes #604 and says `Part of #370`, and the merge question.
