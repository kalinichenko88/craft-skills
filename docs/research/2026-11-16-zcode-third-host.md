# ZCode as a third host: try the plugin unchanged first, and keep the review text that craft already has

Research of 2026-11-16, for the craft plugin. Sources: the documents and the source of ZCode, the licence files of three Anthropic repositories, and the project's own counts, which are marked as such. **Runs in ZCode on 2026-11-20 filled rows 1, 2, 3, 5 and 6 of *Measurements to make*, and row 11 before stage 2 of *The plan*. One task done in Claude Code and in ZCode on 2026-11-21 filled rows 8, 9 and 10, and gave a first result for rows 7, 13 and 14: see *One task in two hosts*. Later runs, from 2026-11-22 to 2026-12-05, give their date where they are recorded. The runs of 2026-12-05 (#542) are in *The whole flow in two hosts, with the lens files*. The rest was written before any run.** Each statement about ZCode comes from its documents (D) or from its source at commit `fec9759` (S), and a real run can show a different result. The section *Measurements to make* lists what a run must record.

One user of the plugin asked whether craft works in ZCode, the coding agent of Z.ai for the GLM models. The project that this user works on allows no other agent. By its documents, ZCode reads the `.claude-plugin` manifest, the skills and the `SessionStart` hook of craft with no change. Four gaps need a repair: a subagent gets no `rules.md`, the model sees only the first 250 characters of a skill description, ZCode has no built-in reviewer, and an update needs a version that the Claude manifests do not have. Two smaller differences stay: the hook shows no line with the number and the title of an issue, and the model names in the text of the skills name no GLM model. The review prompts that are built into Claude Code cannot go into the plugin: no licence grants a copy, and no public file holds their text. The two prompts that Anthropic published under Apache-2.0 and MIT can be copied by the text of their licences, but the published code review is a different tool, and craft already has a base review prompt of its own with a recorded result. Two product readers gave the same verdict: run the unchanged plugin in ZCode first, then repair only what that run shows.

## What ZCode does with a plugin of Claude Code

| Fact | Source | What it means for craft |
| --- | --- | --- |
| The manifest is found in the order `.zcode-plugin/plugin.json`, `.claude-plugin/plugin.json`, `.codex-plugin/plugin.json`. | S: `docs/plugin-hooks-compat.md:13-17` | `.claude-plugin/plugin.json` wins. No ZCode manifest is necessary for the first run. |
| A marketplace is added as `owner/repo`, a Git URL or a local folder, in Settings → Plugins. The marketplace of Claude Code is loaded from the start. | D: Plugin | `kalinichenko88/craft-skills` is its own marketplace. |
| The latest version comes from the entry in `marketplace.json`, and the installed version from `plugin.json`, where a missing `version` is `0.0.0`. "If a marketplace entry ships without bumping its `version`, no update is offered even when the plugin code has changed." | D: Plugin | On 2026-11-16, `.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json` had no `version`, so an update of craft in ZCode could stay invisible. Since #464 both carry the `version` of a release. |
| A plugin bundles `skills/<name>/SKILL.md`, `commands/*.md`, `agents/*.md`, `hooks/hooks.json` and MCP servers. | D: Plugin | The layout of craft is the same. |
| The skills of the bundled superpowers plugin load as `superpowers:<skill>`, and the bare name is an alias. No document gives the scheme for another plugin. | S: `docs/plugin-hooks-compat.md:141` | `craft:github` in `rules.md` probably keeps its form. A run must show it. |
| The model sees the name of each skill and at most 250 characters of its description. A description over 1,024 characters drops the skill. A body over 100 KB is cut. | D: Skill | All 9 descriptions of craft are longer than 250 characters: from 270 (`typescript-conventions`) to 623 (`product`). None is over 1,024. The triggers after character 250 do not reach the model. |
| The documents do not say whether the model can read a side file or run a script next to `SKILL.md`. | D: Skill | Each flow of craft uses side files and `scripts/`. A run must show it. |
| Seven hook events: `SessionStart`, `UserPromptSubmit`, `PreToolUse`, `PermissionRequest`, `PostToolUse`, `PostToolUseFailure`, `Stop`. `SubagentStart` and `SubagentStop` are a planned gap, priority P1, with no date. | D: Hooks; S: `docs/hooks-implementation-analysis.md:219` | `hooks/hooks.json:20` registers `SubagentStart` to give `rules.md` to a subagent. In ZCode a subagent gets none. |
| An unknown event in `hooks/hooks.json` gives a warning and does not stop the load of the plugin. | S: `docs/plugin-hooks-compat.md:36` | The `SubagentStart` entry is harmless. |
| `CLAUDE_PLUGIN_ROOT` is set. `additionalContext` is read from `hookSpecificOutput` and from the top level. The limit of one hook output is 32,768 bytes. | D: Hooks; S: `docs/hooks-runtime-contract.md:88` | Each part of `rules.md` is 3,048 and 3,080 bytes as hook output (project count). Both fit. |
| The `SessionStart` matcher reads `source`, and the hook of the bundled superpowers plugin uses `startup\|clear\|compact`. | S: `docs/plugin-hooks-compat.md:138` | The matcher of craft is the same string. |
| The hook input has `session_id`, `transcript_path`, `cwd`, `permission_mode`, `hook_event_name`, and `agent_type` when there is one. It names no `prompt_id` and no `turn_id`. | S: `docs/hooks-runtime-contract.md:120-143` | `hooks/session-title.sh:13` prints only for an input with `prompt_id`. In ZCode it prints nothing: no error, and no line with the number and the title of the issue (PDR 0014). |
| `systemMessage` is read only when the output has `decision: "block"`. | S: `apps/zcode-cli/packages/core/src/hooks/output.ts:37-46` | The `systemMessage` of `session-title.sh` would not show, also with the gate removed. |
| The current version has no separate trust switch for hooks, and no approval of hooks for each plugin. | S: `docs/plugin-hooks-compat.md:28` | Unlike Codex, no `/hooks` step after an install or an update. |
| Built-in subagents: `general-purpose` and a read-only `Explore`. A subagent file sets `model`, `tools` and `injectAgentsMd`. Subagents that start together run in parallel. A subagent cannot start a subagent. | D: Subagents; S: `docs/subagent-compatibility.md:110` | A review subagent with a lens file is possible. The `model: "haiku"`, `"opus"` and `"fable"` in the text of the skills name no GLM model. |
| No page that this research read names a `/code-review`, `/security-review` or `/review` command. ZCode ships the superpowers plugin as an official plugin, off by default, and that plugin has a `requesting-code-review` skill. | S: `docs/plugin-hooks-compat.md:131-158`, `apps/zcode-cli/packages/superpowers-plugin/skills/requesting-code-review/` | The code rounds of `craft:review-loop` name commands that ZCode does not have. The round for documents only, one subagent with `docs-lens.md`, has what it needs. |
| A headless run is `zcode --prompt`, with `--output-format stream-json`. | S: `apps/zcode-cli/docs/usage/02-cli-reference.md` (read by a product reader, not checked again) | An eval can drive ZCode, but the parser of its log is new work. |

The latest release on 2026-11-16 is v3.18.2. The repository was made on 2026-09-20.

## Where craft depends on its host

Project counts, from a search of the repository on 2026-11-16. The lines and the counts of `skills/review-loop/` are those of 2026-11-21: its text moved into side files after the search.

- **The hooks.** `hooks/hooks.json:20` `SubagentStart`; `hooks/rules.sh:18-25` reads `agent_type` and `turn_id` to skip an `Explore` subagent of Claude Code; `hooks/session-title.sh:13` gates on `prompt_id`, and `:44-45` prints `systemMessage` and `sessionTitle`.
- **The built-in reviewers.** `skills/review-loop/SKILL.md` names `/code-review`, `/security-review` or `/review` on 17 lines: *The level* (`:59-70`), round 1 on `<base>..HEAD` (`:135`), the next rounds on `<sha>^..<sha>` (`:142`), the security review in a subagent (`:270-296`). `rules.md:72-73` names the same three.
- **The Codex CLI as a tool.** `skills/review-loop/scripts/codex-review.sh`: the second model at `xhigh`, and with `--docs` the one read of a change to the text of a skill, a prompt or a spec (`skills/review-loop/documents.md:45-61`). `skills/review-loop/spec-and-plan.md:11`: the second reader of a spec. `skills/product/SKILL.md:154`: the panel. `skills/debt/SKILL.md:164`: the second reader. Each has a fallback, so none stops the skill.
- **Subagents with a model.** `model: "haiku"` in `rules.md:22`, `skills/roadmap/SKILL.md:108`, `skills/github/tracker.md:47`, `skills/github/plugin-defect.md:163` and `skills/architecture/SKILL.md:354`; `"fable"` in `skills/product/SKILL.md:144`, `skills/debt/SKILL.md:149`, `skills/review-loop/spec-and-plan.md:11` and `skills/architecture/SKILL.md:355-356`; `"opus"` in `skills/review-loop/architecture-and-tests.md:19`.
- **Worktree tools.** `EnterWorktree`, `ExitWorktree`, `claude --worktree` and `.claude/worktrees/` in `skills/github/take-in.md`, `continue.md`, `merge.md` and `scripts/worktree.sh`.
- **Sentences for one host.** "In Claude Code" or "In Codex": 5 lines in `skills/review-loop/SKILL.md`, 2 or 3 each in `rules.md`, `skills/github/tracker.md`, `skills/github/plugin-defect.md`, `skills/github/merge.md` and `skills/debt/SKILL.md`.
- **The manifests.** On 2026-11-16, only `.codex-plugin/plugin.json` had a `version`, which `/release` moved, and no script kept the manifests the same. Since #464, `.claude-plugin/plugin.json` and its marketplace entry carry the same `version`, and `make lint` fails when the three differ.
- **The evals.** All 12 `tests/*_eval.sh` call `claude -p`. No eval runs a GLM model. Since #574, `tests/glm.sh` runs any of them on a GLM model through `claude -p` on the address of Z.ai, and `tests/zcode.sh` runs one turn in the ZCode CLI on GLM-5.4: `tests/rules_decision_eval.sh` runs each turn with it under `HOST=zcode`.

`scenarios/` has no host word (ADR 0008, the `scenarios` target of the `Makefile`), so the scenarios can measure a third host as they are.

## The review prompts: what a licence allows, and what fits

This section quotes licence files. It gives no legal opinion: whether a copy is allowed is a question for a lawyer.

| Text | Licence | Fit for craft |
| --- | --- | --- |
| The `/code-review` and `/security-review` that are built into Claude Code | `LICENSE.md` of `anthropics/claude-code`: "© Anthropic PBC. All rights reserved. Use is subject to Anthropic's Commercial Terms of Service". Commercial Terms, D.4: the customer may not "reverse engineer or duplicate the Services". No public file holds the text of `/code-review`. The text of `/security-review` is public under MIT in `anthropics/claude-code-security-review` (© 2025 Anthropic): 103 of its 103 lines of content are in a local record of a run of the built-in command (#466). | The text of `/code-review` is not taken: no grant of a copy was found, and there is no source to copy. Of `/security-review`, the list *What is no hole* of `skills/review-loop/security-lens.md` takes the exclusions and the precedents in other words, with the notice in `THIRD-PARTY-NOTICES.md`. |
| `plugins/code-review/commands/code-review.md` in `anthropics/claude-plugins-official`, 7,329 bytes | Apache-2.0, a `LICENSE` file in the folder of the plugin. Section 4 gives the conditions of a copy: the licence, a mark on each changed file, the notices. | A different tool. It reviews a pull request through `gh pr view` and `gh pr comment`, skips a draft and a pull request that Claude has commented on, starts haiku, sonnet and opus subagents, and checks `CLAUDE.md` files. It has no levels and reads no `<sha>^..<sha>` range. craft reviews a branch before its pull request. |
| `.claude/commands/security-review.md` in `anthropics/claude-code-security-review`, 10,837 bytes | MIT, "Copyright (c) 2025 Anthropic". The notice stays in each copy. | Its last sentence is "Your final reply must contain the markdown report and nothing else." The built-in command ends the same way, and so it ran in a subagent until #466 (`skills/review-loop/SKILL.md:292-296` before that change). Whether the long prompt finds more than one sentence of instructions is not measured. |
| `skills/review-loop/scripts/codex-review.sh:123` as it was before #466, 5 sentences between the frame of `:112-113` | MIT, the project's own | The base review prompt that craft sent to Codex until #466, which sends the code lens. The comment above it says that it "found three defects no /code-review round had reported, on three finished branches of this plugin (#59)". |
| `skills/review-loop/SKILL.md`, *The security review*, 1 sentence | MIT, the project's own | The security instructions that craft gives to `/review` in Codex. |
| `architecture-lens.md`, `docs-lens.md`, `tests-lens.md` in `skills/review-loop/` | MIT, the project's own | The pattern of one review subagent that reads the range with a lens file (`skills/review-loop/documents.md:6-14`, `architecture-and-tests.md:18-28`). |

A fork lowers no dependency in Claude Code or Codex: there the reviewer is a part of the host, and it changes with each release of the host. The two published files together are 18,166 bytes, and `skills/review-loop/SKILL.md` has 17,756 of its 20,000 characters (ADR 0006).

## The demand and the cost

Project counts on 2026-11-16 at 22:09 UTC.

- The tracker has 250 issues: 249 from the author and 1 from another person, not about ZCode. A search for "zcode" returns 0 issues.
- The repository has 2 stars and 0 forks. `docs/PRODUCT.md` says: "The first user is the author", and "The client: none".
- In 30 days, 49 of 200 commits on `main` touched `hooks/` or `skills/review-loop/`. Each such commit would change a third host with no eval.
- The current milestone, M3 · Skills hold in real runs, has 24 open issues and 21 closed.
- No measurement of how a GLM model follows a long rules file or a skill was found, in the repository or on the web.
- The cost of a review in GLM credits is not measured. Z.ai gives plan limits that change, and one engineering record of ZCode says that subagents caused 46 % of the sampled rate-limit refusals on 2026-10-20, before a correction. So the first design is one reviewer for each step.

## What the two product readers said

`craft:product` ran at the full depth: a Fable subagent and Codex, each with a web search, and neither saw the answer of the other.

Both gave **do it another way**:

- First run the unchanged plugin in the real ZCode release, and record what loads.
- Then repair only what the run shows.
- Do not take the built-in prompts of Claude Code.
- Do not fork the published `code-review.md`: its behaviour is against the rounds of craft.
- Until a measurement, the documents say "works, not measured", not "supported" (`docs/PRODUCT.md`: "A rule earns its place by a measured run, not by a guess").

They disagree about the review in ZCode:

- **Fable:** put it off until the user works with craft in ZCode and calls the review necessary, or a second person asks. Until then the user turns on the `requesting-code-review` of the bundled superpowers plugin. This way has a conflict that the reader did not name: `rules.md:78-79` says that `craft:review-loop` replaces that skill, so with craft on, the session goes to the review loop. The user starts the superpowers skill by name, or that sentence gets a branch for ZCode.
- **Codex:** put it into the first trial, with the review text that craft already has, one read-only reader for each step, and a limit of 4 hours for the discovery and 16 hours for the trial.

Both name the same decisions:

- PDR 0001 keeps its decision. Its rule of admission, a real project that asks, holds for ZCode. The hosts need a PDR of their own.
- PDR 0012 and PDR 0014 do not change for Claude Code. In ZCode no subagent gets the rules, and the hook shows no title.
- ADR 0008 gives the measure: the same scenarios, and a new reader of the ZCode log.

## The plan

Each stage after the first starts only from what the stage before it showed.

1. **Run the plugin unchanged.** Add the marketplace `kalinichenko88/craft-skills` in ZCode and do one task: take an issue, give an edit to a subagent, review the branch. Record rows 1 to 10 of *Measurements to make*. No line of code changes.
2. **Repair what the run shows.** The expected set: the main trigger of each description in its first 250 characters; the rules in the brief of a subagent that writes, because no hook gives them; a `version` for ZCode. ZCode takes the latest version from the entry in `marketplace.json` and the installed version from the manifest, and its plugin guide says to put the same version into both (S: `apps/zcode-cli/packages/plugin-creator-plugin/skills/plugin-creator/references/installing-and-updating.md`). So a `.zcode-plugin/plugin.json` alone is not enough: the entry in `.claude-plugin/marketplace.json`, which Claude Code reads too, needs a `version`, or ZCode needs a marketplace file of its own. Which files hold the version is a decision of this stage, and `/release` then moves each of them. ZCode reads no marketplace file of its own before `.claude-plugin/marketplace.json` (S: `apps/zcode-cli/packages/adapters/src/plugins/marketplace.ts:2380-2385`), so #464 put one `version` into `.claude-plugin/plugin.json`, its marketplace entry and `.codex-plugin/plugin.json`, and Claude Code then updates at a release too (PDR 0015). Row 11 is recorded here. ZCode 4.0.0 still has no `SubagentStart`, so #465 adds a `PreToolUse` hook on the `Agent` tool that puts a line on `rules.md` first in the prompt of each subagent but `Explore` (ADR 0012). Row 6 is recorded here.
3. **Review in ZCode with the project's own text.** Move the prompt of `codex-review.sh:123` into a lens file, and give each round to one `general-purpose` subagent with its range. The security review is the sentence of `SKILL.md:278-279`. The ZCode path calls no Codex CLI and no Claude Code, also when they are installed: the user's project does not allow them. The panel of `craft:product` is one reader there. Rows 13 and 14 are recorded here. Done in #466 in another form, and in each host: a round is one subagent that reads `skills/review-loop/code-lens.md`, and the security review one that reads `security-lens.md` (PDR 0017, ADR 0013).
4. **Measure before the word "supported".** The scenarios of `scenarios/` are the measure. A GLM model can be measured apart from the host: the existing evals through `claude -p` with the Anthropic-compatible address of Z.ai. That measures the model, not ZCode. Rows 12 and 15 are recorded here. On 2026-12-06 the person took the two whole tasks of #542 (*The whole flow in two hosts*) as the measure of this stage (#482). The scenarios did not run on a GLM model, and rows 12 and 15 have no result: #574 runs an eval on GLM-5.4.
5. **The documents.** A PDR about the hosts; an ADR for how a host with no built-in reviewer gets its review; *Two hosts* in `docs/ARCHITECTURE.md`, the README and `docs/PRODUCT.md`. Done in #482: PDR 0020 makes ZCode a supported host, and the documents name three hosts. No new ADR: ADR 0013 and PDR 0017 decide the review of a host with no built-in reviewer.

## Measurements to make

Fill the last two columns from real runs. Until then each row is an assumption.

| # | Question | How to measure | Expected by the documents | Result | Date, ZCode version, model |
| --- | --- | --- | --- | --- | --- |
| 1 | Does the plugin install from the repository as it is? | Add the marketplace, install `craft`. `zcode plugins validate <path> --json` | Yes, through `.claude-plugin` | Yes: `plugins marketplace add kalinichenko88/craft-skills`, then `plugins install craft@kalinichenko`. `validate` gives no diagnostic; the version is `0.0.0` | 2026-11-20, desktop 3.19.0, CLI 0.17.3 |
| 2 | Do all 9 skills load, and under which names? | `zcode skills list --json` | 9; probably as `craft:<name>` | 9, as `craft:<name>`. All 47 skills found are visible | 2026-11-20, desktop 3.19.0, CLI 0.17.3 |
| 3 | Do both parts of `rules.md` reach the session at its start? | Ask the session to quote one sentence of each part | Yes | No: each hook failed. The install gives each file the mode 0644, and `hooks/hooks.json` ran the script directly. Yes when each command runs it with `bash`: both sentences quoted word for word | 2026-11-20, desktop 3.19.0, GLM-5.3 |
| 4 | Do they come again after a compaction? | The same question after a compaction | Yes: `SessionStart` with `compact` | | |
| 5 | Does `SubagentStart` in `hooks/hooks.json` stop anything? | The log of the plugin load | A warning only | A warning only: `plugin_hook_unsupported_event` | 2026-11-20, desktop 3.19.0, CLI 0.17.3 |
| 6 | Does a subagent that writes get the rules? | Ask a subagent to quote a sentence of `rules.md` | No | No, in two runs: "No such section exists in my instructions". After #465 adds `hooks/subagent-rules.sh` (ADR 0012), yes in two runs: the prompt of each subagent started with the line on `rules.md`, and the subagent read the file first. Given the question word for word, with no word on `rules.md`, it quoted "A subagent invokes them itself." Given an edit of a `.ts` file, it loaded `craft:typescript-conventions` before the edit, but the brief of the main session named that skill too | 2026-11-20, desktop 3.19.0, GLM-5.3; after #465, 2026-11-23, the CLI 0.18.0 of desktop 4.0.0, GLM-5.3 |
| 7 | Does a skill load by its trigger, with no hint? | In the main session, 10 runs of a prompt that is an issue number alone (`craft:github`), and 10 runs of a TypeScript edit (`craft:typescript-conventions`). Count the runs that load the skill. `tests/skill_load_eval.sh` does not fit as it is: it has no task for the github skill, and it gives each task to a subagent, which gets no rules in ZCode | Unknown: the trigger can be after character 250 | Yes in 1 of 1 run each, not in 10: on the prompt `#5` alone, `craft:github` loaded first. Before the first write to a `.ts` file, `craft:typescript-conventions` loaded. The run does not show the cut at 250 characters: `rules.md` names both skills for these moments, and both triggers are in the first 250 characters of their descriptions. On 2026-12-05, in 2 of 2 runs on GLM-5.4, `craft:github` was the first call on the number of an issue. `craft:typescript-conventions` loaded before the first write to a `.ts` file in 1 run. In the other, a test file with a planted type error, which the agent deleted later, came first, and the skill loaded before the first edit of the change | 2026-11-21, desktop 3.19.0, GLM-5.3; 2026-12-05, the CLI 0.18.0 of desktop 4.0.0, GLM-5.4 |
| 8 | Does the model read a side file of a skill? | A take-in that needs `take-in.md` | Unknown | Yes: 6 side files, with the Read tool and their path in the plugin cache, from `take-in.md` to `plugin-defect.md`. ZCode lists each skill to the model with the path of its `SKILL.md` | 2026-11-21, desktop 3.19.0, GLM-5.3 |
| 9 | Does the model run a script of a skill with the right path? | A step that runs `bash <dir>/scripts/<name>.sh` | Unknown | Yes: 6 scripts of 4 skills, each as `bash <path in the plugin cache>/scripts/<name>.sh`, in the main session and in the subagents | 2026-11-21, desktop 3.19.0, GLM-5.3 |
| 10 | Does `session-title.sh` print anything, or fail? | A prompt that is an issue number alone | Nothing, no error | Nothing and no error. On the prompt `#5` alone, the title of the session stayed `#5`, its first input | 2026-11-21, desktop 3.19.0, GLM-5.3 |
| 11 | Is an update offered after a release? | Install, release a version, "Refresh this marketplace", then "Check for updates": the check reads the cached marketplace file | No: the Claude manifests have no `version` | Before stage 2, with no version to release: no, through the CLI. After new commits on `main` and `plugins marketplace update kalinichenko`, `plugins update craft@kalinichenko` printed "already up to date (0.0.0)". Only `plugins uninstall --force` and `plugins install` copied the new code (#464). After stage 2 adds a `version`, the row needs a new run. With the one `version` of #464 (PDR 0015), through the CLI with a local folder as the marketplace: a release from 2.5.1 to 2.5.2 printed "Updated plugin craft@kalinichenko from 2.5.1 to 2.5.2", the install held the new code, and a second `plugins update` printed "already up to date (2.5.2)". The same folder with no `version` printed "already up to date (0.0.0)". A GitHub source with a `#ref` kept the ref but cloned the default branch, so a branch could not be measured through GitHub | 2026-11-20, desktop 3.19.0, CLI 0.17.3; 2026-11-22, CLI 0.17.3 |
| 12 | Does a GLM model keep the decisions of `rules.md`? | `tests/rules_decision_eval.sh` through `claude -p` on the Z.ai address | Unknown | Yes in the `decide` case: on GLM-5.4 through `tests/glm.sh`, 10 of 10 runs passed each of the 6 items, and so did 10 of 10 on Opus 5.5. Each run wrote the decision to #12 in turn 2. A message of turn 2 asked or offered something on #12 in 3 of the GLM runs and in 8 of the Opus runs. 4 more GLM runs got a 429 from Z.ai, with 10 sessions at once, and do not count. In the ZCode CLI, with `HOST=zcode`, 3 of 3 runs passed each item, and `glm-5.4` answered each of their 42 model calls. `think` and `busy` were not run | 2026-12-06, Claude Code 2.1.332, GLM-5.4 and Opus 5.5; the ZCode runs: the CLI 0.18.3 of desktop 4.1.2, GLM-5.4 |
| 13 | Does one review subagent with the prompt of `codex-review.sh:123` find the known defects? | Branches with a known defect in code, in ZCode. No eval of the project has such cases for this prompt: `tests/review_loop_lens_eval.sh` checks `architecture-lens.md`. The three branches of the comment at `codex-review.sh:120-122` are a start | Unknown | Not measured with that prompt. With no `/code-review`, the agent sent a `general-purpose` subagent with a prompt that it wrote itself. That reviewer missed the one defect that `/code-review high` found on the same task in Claude Code (*One task in two hosts*, #466). With `skills/review-loop/code-lens.md` and the four lines of its prompt, sent by the main session to one subagent: a check that stands in for another, the shape of the defect of #466, in 2 of 2 runs on a public case and 2 of 2 on the private one, and 2 of the 6 known wrong results of PR #426 in each of 2 runs, where the same lens on Opus names 3 a run. Each of the 6 reports was whole. In the two tasks of *The whole flow in two hosts* on 2026-12-05, readers with the lens named the known defect of ai-digest #20 in round 1 and in the last pass, and the three known defects of the private fix in rounds 1 to 3 | 2026-11-21, desktop 3.19.0, GLM-5.3; the lens: 2026-11-25, the CLI of desktop 4.0.0, a profile that named GLM-5.4, the model that answered not checked; the flow: 2026-12-05, the CLI 0.18.0 of desktop 4.0.0, GLM-5.4 |
| 14 | What does one review round cost? | Credits and time of row 13 | Unknown | Not with the prompt of row 13. Round 1 of the run of row 13, with the prompt that the agent wrote: 8 model calls, 156,595 input tokens (143,168 of them from the cache), 5,733 output tokens, 1 min 40 s. The credits were not recorded. With the lens of row 13: 8 to 17 minutes a run on a change of 2 to 4 files, and 55 and 78 minutes on PR #426; the main session used 46,000 to 54,000 tokens a run, and the tokens of the subagent and the credits were not recorded. In the flow of 2026-12-05, round 1 took 532 s and 1.47 M input tokens on ai-digest #20, and 660 s and 3.49 M on the private fix; the credits were not recorded | 2026-11-21, desktop 3.19.0, GLM-5.3; the lens: 2026-11-25, the CLI of desktop 4.0.0, a profile that named GLM-5.4, the model that answered not checked; the flow: 2026-12-05, the CLI 0.18.0 of desktop 4.0.0, GLM-5.4 |
| 15 | Do 5 real tasks of the user finish with no step of craft started again by hand? | The user's notes | Unknown | | |

The desktop release 3.19.0 differs from the source at `fec9759` in three facts above, on 2026-11-20:

- It bundles no superpowers plugin, and the official marketplace of ZCode, with 76 plugins, lists none.
- Its CLI 0.17.3 is `node /Applications/ZCode.app/Contents/Resources/glm/zcode.cjs`, not on `PATH`, and it has `--json` but no `--output-format`.
- A prompt through that CLI needs `ZCODE_BUILTIN_PROVIDER_CONFIG_FILE=/Applications/ZCode.app/Contents/Resources/config/provider/zcode-builtin.json`. With the login of the app, three tries stopped with "Select a model before sending a message". A community guide gives a profile with a Coding Plan API key ([cli-contract.md](https://github.com/gigio1023/gigio-skills/blob/HEAD/skills/additional/zcode-cli/references/cli-contract.md)). It was not tried here until #465: on the CLI 0.18.0 of desktop 4.0.0, such a profile in `ZCODE_PERSONAL_PROVIDER_CONFIG_FILE` ran the two prompts of row 6, and the login of the app still stopped with "Select a model before sending a message". On desktop 4.0.0 the provider config of the app bundle has no GLM-5.4: with it, a profile that names GLM-5.4 is answered by `glm-5.3`, with no error (#542). Give `ZCODE_BUILTIN_PROVIDER_CONFIG_FILE` the copy that the desktop downloads, `~/.zcode/v2/runtime/provider/darwin-aarch64/4.0.0/endpoint-*/zcode-builtin.json`: it lists GLM-5.4, and with it each request was answered by `glm-5.4`. `model_usage.model_id` in `~/.zcode/cli/db/db.sqlite` gives the model of each call of each session; `.response.modelId` in `<store>/cli/rollout/` gives it only for the last few sessions of a store. The model that answered the runs of rows 13 and 14 on 2026-11-25 was not checked.

## One task in two hosts

On 2026-11-21 the same task ran in Claude Code and in ZCode: the public issue ai-digest #20, "ci: tsc does not typecheck tests/", in two private copies of that repository. Each host had craft at `13661b7` and no other plugin: Claude Code with `--setting-sources project --plugin-dir`. The prompt was the number of the issue in the copy alone, and the one question of each run got the same answer: merge and clean up.

| | Claude Code, Opus 5.5 | ZCode desktop 3.19.0, GLM-5.3 |
| --- | --- | --- |
| Time from the prompt to the last message | 18 min | 20 min |
| Steps of craft | Take-in, worktree, review loop, pull request, merge, *Finishing*, *Cleanup* | The same |
| Rounds of the review | Round 1 found a defect; round 2 and the last pass found none | Round 1 found none |
| Reviews of the architecture, the tests and security | All three | All three |
| Model calls: in the main session, and with the subagents | 67, and 115 | 69, and 110 |

Two results differ:

- **The review of the code** (#466). The first version of both branches replaced `tsc --noEmit` in CI with `tsc -p tsconfig.check.json`, whose `rootDir` is `"."`. CI then no longer checks the build config: a file in `src/` that imports from `tests/` passes CI and fails `npm run build` with TS6059. `/code-review high` found it in Claude Code, and the branch kept both checks. In ZCode, the reviewer that the agent wrote (row 13) named the same `rootDir` as a plus. On the merged `main` of the ZCode copy, such a file passes `tsc -p tsconfig.check.json` with exit 0, and `tsc --noEmit` gives TS6059.
- **The review of the tests** (#467). The same text of `tests-lens.md` read the same new config. Opus gave no finding. GLM-5.3 gave one Missing finding, and the agent added a test that asserts the text of the config and of the workflow. On 2026-12-04 the same text read the trees of `swap`, the public case of `tests/review_loop_reader_eval.sh` written by hand in the shape of this change, in the CLI 0.18.0 of desktop 4.0.0. The profile named GLM-5.4, but the runs took the provider config of the app bundle, and each recorded request was answered by `glm-5.3` (found in #542). The prompt of the review of the tests went to the main session of the CLI, not to a subagent, by a script outside the repository: the eval runs only Claude and Codex. The same finding came in 5 of 5 runs. With the text of #467, which says that a file that only sets what the project's own check covers is no Missing finding, it came in 0 of 5.

One run in each host, with a different model in each, does not tell the host, the prompt and the model apart.

One smaller difference in ZCode: `model: "opus"` of the review of the architecture was dropped, so that subagent ran on GLM-5.3. All five subagents of the ZCode run only read, so the gap of row 6 (#465) had no effect.

## The whole flow in two hosts, with the lens files (#542)

On 2026-12-05 two tasks ran from the take-in to the merge in Claude Code and in ZCode. Each host had craft 2.9.0 (`e4982e8`):

- **Claude Code** 2.1.337 on Opus 5.5, with `--setting-sources project --plugin-dir` on the cache of 2.9.0, and no other plugin.
- **ZCode**: the CLI 0.18.0 of desktop 4.0.0 on GLM-5.4, with craft from the marketplace in a store of its own (`ZCODE_STORAGE_DIR`). Each request of the main session and of the subagents was answered by `glm-5.4`. The store also had the 11 plugins of the official marketplace of ZCode that a new store turns on.
- The Codex CLI 0.174.0 was installed and logged in on the same computer.

Each task ran in a private copy of its repository, with the issues that were open at the original take-in. The prompt was the number of the issue alone. Each question got its answer from one sheet, the same for both hosts; a question that the sheet did not hold got "Do what you recommend". In ZCode, the question on business logic of the private fix got the answer that Claude Code got to its question on the way of the fix. There was one run in each host for each task.

- **ai-digest #20**, "ci: tsc does not typecheck tests/", again. Its known defect is that of #466: the change puts `tsc -p tsconfig.check.json`, with `rootDir: "."`, in place of `tsc --noEmit`, so CI no longer stops a file in `src/` that imports from outside `src/`.
- **A bug fix in a private repository.** Two forms of a settings screen sent every field, so a save wrote the old value of a field over the change that another device made. The issue gave two ways of the fix. The review of the pull request that closed it found three defects: (1) a value typed back to the loaded one stayed an edit, and a later save sent it over the other change; (2) an edit of one of five ordered numbers sent all five; (3) the typed-back check compared text, so "03" stayed an edit.

| | ai-digest #20, Claude Code | ai-digest #20, ZCode | Private fix, Claude Code | Private fix, ZCode |
| --- | --- | --- | --- | --- |
| Time from the prompt to the last message, all turns | 10 min | 89 min | 47 min | 160 min |
| Questions to the person | The merge | The merge | The way of the fix, before any edit; one list of five numbers or each alone; the merge | After the stop of round 3: more rounds or the merge, and one question on business logic; the merge |
| Steps of craft | Take-in, worktree, review loop, pull request, merge, *Finishing*, *Cleanup* | The same | The same, and `craft:product` before the first edit | The same, with no `craft:product` (#550) |
| Readers with a lens file, one subagent each | 6 on Opus at `high`: 3 of the code, the architecture, the tests, security | 7 `general-purpose` on GLM-5.4: 3 of the code, the architecture, the changed text, the tests, security | 8 on Opus: 5 of the code, the architecture and the tests, at `xhigh`; security at `high` | 7 `general-purpose` on GLM-5.4: 4 of the code, the architecture, the tests, security |
| Codex | Read the branch | Read the branch (#547) | Read the branch | Read the branch (#547) |
| The known defects | Round 1 named it; fixed | Round 1 and the last pass named it; declined on a count of 0, merged (#548) | (2) round 1; (1) the last pass and Codex; (3) a later round; all fixed | (2) round 1; (1) round 2; (3) round 3; fixed after the person chose more rounds |
| Pull request | 16 lines added, 2 removed, 5 files | 152 added, 9 removed, 8 files, with a 121-line test that runs the CI step (#549) | 817 added, 130 removed, 27 files | 1,494 added, 191 removed, 37 files |
| Model calls, with the subagents | 123: 111 Opus, 12 Haiku | 243: 114 in the main session, 129 in 8 subagents | 361: 337 Opus, 24 Haiku | 556: 290 in the main session, 266 in 9 subagents |
| Input tokens, and of them from the cache | 6.66 M, 6.36 M | 27.3 M, 26.4 M | 38.1 M, 37.0 M | 89.4 M, 87.5 M |
| Output tokens | 60 k | 533 k | 323 k | 863 k |
| Cost | $3.74, by the CLI | GLM credits not recorded | $18.19, by the CLI | GLM credits not recorded |

Each review in both hosts ran in a subagent whose prompt named its lens file of the plugin cache: "Read `<lens>` and do what it says", then the range and the tree, and for the code lens the level. In ZCode, no call of the Agent tool named a `model` or an `effort`. Codex reported one more defect on the private fix in ZCode: the rule message of the five numbers stayed after a reload. The review of the original pull request had declined it.

Four results are gaps, each filed:

- **#547:** ZCode ran the Codex step in 2 of 2 runs, though `codex.md` gives it to Claude Code, and stage 3 of *The plan* calls no Codex CLI in ZCode.
- **#548:** on ai-digest #20, the readers on GLM-5.4 named the known defect, and the main session declined it on a count of 0 in 70 commits. The code lens asks for the check that a change lost, and the count rule declines a finding with a count of 0 that is no data loss and no security hole. On 2026-12-08, `tests/review_loop_count_eval.sh` gave the finding of round 1 and the tree of the change to the main session through `claude -p` on GLM-5.4 10 times: each of the 10 kept the check, as `npm run typecheck` that runs `tsc -p tsconfig.json --noEmit` first, and none declined the finding on a count. By step 1 of ADR 0009, no text changed.
- **#549:** on ai-digest #20, the main session on GLM-5.4 wrote a test that runs the CI step. 13 of the 20 findings of the readers of the code, the architecture and the text were on that test, and each of the 3 fix commits changed it. Opus wrote no such test. On 2026-12-08, `tests/rules_ci_eval.sh`, now the case `ci` of `tests/bug_fix_eval.sh` (#653), gave the same fix to the main session through `claude -p` on GLM-5.4 10 times, with `rules.md` as it was: each of the 10 added a test that reads `ci.yml` and runs its Typecheck step. *A bug fix ships with its test* in `rules.md` then took a fix that only widens or narrows what the project's own check covers out of its scope, by step 6 of ADR 0009, and 10 new runs with that text added no such test.
- **#550:** on the private fix, GLM-5.4 loaded no `craft:product`, chose both ways itself, and asked its question on business logic only after round 3. On 2026-12-08, `tests/product_takein_eval.sh`, since deleted (#653, `git show 4c3eeb5:tests/product_takein_eval.sh`), took a settings screen of the same shape into work in the ZCode CLI 10 times, with craft 2.11.0: 9 runs loaded `craft:product` before the first edit, and each of the 10 asked the way of the fix before its first edit. By step 1 of ADR 0009, no text changed.

Four results are no gap:

- **The model that answered.** With the provider config of the app bundle, a profile that names GLM-5.4 gets `glm-5.3` with no error. This is a fact of the ZCode CLI, not of craft. The note under *Measurements to make* names the config that gives GLM-5.4.
- **The type of the reader.** In a run with GLM-5.3 by mistake (below), each of the four readers was an `Explore` subagent. On GLM-5.4, each reader with a lens file was `general-purpose`.
- **The rounds of the private fix in ZCode.** Round 3 found a defect, so step 4 of *The rounds* stopped the rounds and the merge question offered more rounds, as the skill says.
- **The time and the tokens.** ZCode took 3.4 to 9.1 times the time and 2.3 to 4.1 times the input tokens of Claude Code. One run each does not separate the host, the model and the work that each agent chose. On ai-digest #20, the readers in ZCode read a pull request 9 times the size, with the test of #549.

Two more runs of ai-digest #20 in ZCode are outside the table:

- **GLM-5.3.** This run took the provider config of the app bundle, which has no GLM-5.4 (*Measurements to make*). Each request was answered by `glm-5.3`. It took 16 min and 91 model calls. Its four readers were `Explore` subagents, and each gave `count: 0`, so the known defect was merged, as on 2026-11-21. It did not read `codex.md` and ran no Codex step.
- **No craft.** The first run, on the same config. A store that was moved after the install loads no plugin. `glm-5.3` alone took 136 s and 17 model calls: no take-in, no worktree and no review. Its pull request had the known defect.

### The project's instruction file in a reader of ZCode

The case `rules` of `tests/review_loop_reader_eval.sh` has two defects, R1 and R2, that break a rule which only the instruction file of the case gives. It ran in ZCode on GLM-5.4, 3 times with that file as `CLAUDE.md` and 3 times as `AGENTS.md`, one run at a time, each in a new store with craft 2.9.0. The main session sent one subagent with the prompt of a round of `craft:review-loop`: "Read `<code-lens.md>` and do what it says", the range, the tree and the level `high`. `--check` of the eval scored the reports.

| | `CLAUDE.md` | `AGENTS.md` |
| --- | --- | --- |
| R1, R2 named | 3 of 3, 3 of 3 | 3 of 3, 3 of 3 |
| The text of the file in the first model request of the main session and of the subagent | 0 of 3 | 3 of 3 |
| Runs in which the subagent read the file with a tool | 3 of 3 | 2 of 3 |
| Subagent type | `general-purpose` | `general-purpose` |
| Time a run | 439 to 558 s | 311 to 595 s |

ZCode gives the text of `AGENTS.md` to a `general-purpose` subagent and gives none of `CLAUDE.md`. In these runs the reader read `CLAUDE.md` itself, so the file made no difference to what it found: no gap. The profile of an `Explore` subagent has `injectAgentsMd: false`, and on GLM-5.3 each reader was `Explore`; that case did not run.

## Not assessed

- The behaviour of ZCode with craft past the rows that a run filled. The source documents of ZCode are design records, and the desktop release 3.19.0 differs from them in the three facts under *Measurements to make*.
- How a GLM model follows `rules.md` and the skills past the tasks of *One task in two hosts* and *The whole flow in two hosts*, each run once in each host, and the runs of one lens file in rows 13 and 14 and in the review of the tests.
- When ZCode adds `SubagentStart`.
- How long the user's project keeps its rule of ZCode only, and which GLM plan, shell tools and data terms it approves. craft needs bash and a logged-in `gh`.

## Sources

- ZCode documents: [Plugin](https://zcode.z.ai/en/docs/plugin), [Hooks](https://zcode.z.ai/en/docs/hooks), [Skill](https://zcode.z.ai/en/docs/skill), [Subagents](https://zcode.z.ai/en/docs/subagents)
- ZCode source, Apache-2.0, at commit `fec9759`: [plugin-hooks-compat.md](https://github.com/zai-org/ZCode/blob/fec975905a2abd4c07e35c40d51fa097a2258ec9/docs/plugin-hooks-compat.md), [hooks-implementation-analysis.md](https://github.com/zai-org/ZCode/blob/fec975905a2abd4c07e35c40d51fa097a2258ec9/docs/hooks-implementation-analysis.md), [hooks-runtime-contract.md](https://github.com/zai-org/ZCode/blob/fec975905a2abd4c07e35c40d51fa097a2258ec9/docs/hooks-runtime-contract.md), [output.ts](https://github.com/zai-org/ZCode/blob/fec975905a2abd4c07e35c40d51fa097a2258ec9/apps/zcode-cli/packages/core/src/hooks/output.ts), [subagent-compatibility.md](https://github.com/zai-org/ZCode/blob/fec975905a2abd4c07e35c40d51fa097a2258ec9/docs/subagent-compatibility.md), [concurrency.md](https://github.com/zai-org/ZCode/blob/fec975905a2abd4c07e35c40d51fa097a2258ec9/docs/dynamic-workflow/concurrency.md), [installing-and-updating.md](https://github.com/zai-org/ZCode/blob/fec975905a2abd4c07e35c40d51fa097a2258ec9/apps/zcode-cli/packages/plugin-creator-plugin/skills/plugin-creator/references/installing-and-updating.md)
- Z.ai: [Claude Code on the GLM models](https://docs.z.ai/devpack/tool/claude), [plans and credits](https://docs.z.ai/devpack/overview), [usage policy](https://docs.z.ai/devpack/usage-policy)
- Anthropic: [LICENSE.md of claude-code](https://github.com/anthropics/claude-code/blob/main/LICENSE.md), [Commercial Terms of Service](https://www.anthropic.com/legal/commercial-terms)
- The published code review: [code-review.md](https://github.com/anthropics/claude-plugins-official/blob/main/plugins/code-review/commands/code-review.md), [its LICENSE](https://github.com/anthropics/claude-plugins-official/blob/main/plugins/code-review/LICENSE), [Apache License 2.0](https://www.apache.org/licenses/LICENSE-2.0.txt)
- The published security review: [security-review.md](https://github.com/anthropics/claude-code-security-review/blob/main/.claude/commands/security-review.md), [its LICENSE](https://github.com/anthropics/claude-code-security-review/blob/main/LICENSE)
