# Changelog

Every release of this plugin, newest first. A line is one commit on
`main`: the skill or area it changed in parentheses, its subject without the
type, and the PR number when it has one. The `/release` skill writes the
section and merges it through a pull request of its own; other pull requests
leave this file alone.

## 3.0.1 - 2027-01-01

### Changed

- (architecture) remove the size checks lines and files of an invariant (#734)
- (release) put only the most visible changes into the notes of a GitHub release (#733)

## 3.0.0 - 2026-12-31

### Added

- (review-loop) start the security review with the last pass, and fix what both find in one commit (#721)
- (tests) print each scenario item that no text gives, and run a row on a change of its scenario (#717)
- (product) write the test of a feature before its code (#716)
- (product) write a plan of tasks from the spec of a feature, and choose who builds each task (#710)
- (github) start a change that has no issue in a worktree too (#706)
- (skill-text) add a skill for writing and changing a skill (#707)
- (bug-fix) find the cause of a bug before the fix (#703)
- (plugin) turn on the steps of craft and remove each skill name of superpowers (#620) (breaking)
- (release) report what the repository gained since the last release, with a reader's verdict (#647)
- (github) review a change before its pull request, also with no issue (#636)
- (product) write the design of a feature with craft alone, before its trigger in #477 (#619)

### Changed

- (review-loop) take the rules that craft:product holds from there, and name a proven move once (#730)
- (pdr) make the next release wait only on the runs of the seven flows in Claude Code (#729)
- (review-loop) put the readers of a review in one table, in a file that round 1 reads first (#728)
- (go-conventions) put the mock of `launcher` into `mocks/` in the positive sample `cli` (#722)
- (architecture) give each folder and module one line, and say why an install is a copy of the repository (#718)
- (tests) remove the recorded sizes of texts and the empty debt list (#715)
- (plugin) delete the 13 old plans of docs/superpowers/plans (#711)
- (hooks) give rules.md to the session in one hook output (#709)
- (adr) accept ADR 0003 again, cut ADR 0011 and ADR 0014 to their decisions, and give the reason for no install step (#708)
- (product) call the document that a feature gets before its code a spec, not a design (#705)
- (plugin) cut what each skill README repeats from its SKILL.md (#704)
- (evals) cut the kept lines, the copied samples, the reads diagnostic and the run log of go-conventions (#698)
- (evals) remove the take-in eval and move the rules_ci case into bug_fix_eval (#695)
- (evals) remove the ZCode runner and the HOST=zcode mode of two evals (#694)
- (adr) record that a cut of skill text needs the eval of its part on the base and on the branch (#692)
- (product) run each flow with craft alone in Codex too (#677)
- (scenarios) remove the take-in eval, its cases and its recorded runs (#673)
- (pdr) keep GitHub only, and revisit it when another person asks for another host (#651)
- (pdr) put the Claude plugin directory off and keep the name craft: craft keeps its scripts (#650)
- (rules) move the procedure of a bug fix from rules.md into craft:bug-fix (#641)
- (product) take the plan and its execution out of what craft takes over from superpowers (#640)
- (product) write the five flows of work with craft alone, and the eval that runs them (#632)
- (pdr) keep the design, drop the plan after the build, and run the flows first (#630)

### Fixed

- (github) list by script the lines of open issues that name a file the merge deleted or renamed (#726)
- (github) map only the citations that a merge can have moved, and send the scout to those alone (#725)
- (rules) load craft:product for a feature whose task holds a worth report (#723)
- (product) wait in Codex for the reader of a spec before the plan and the code (#720)
- (review-loop) make the text, the scenarios and the terms of a review give one answer (#714)
- (github) look for an open session before the first message on a task that continues (#713)
- (github) ask about a defect of the plugin after the merge, not beside the merge question (#712)
- (github) say where take-in gets the person's language when the first message is a bare number (#702)
- (review-loop) end only the processes that a reviewer or the walk started (#693)
- (github) map the citations of each open issue after a merge, and guard what the merge deletes (#696)
- (github) keep the check and the merge question in a project that only says how it merges (#691)
- (debt) cut the two word limits of a debt issue (#681)
- (github) keep a pull request open when its base branch merges (#631)

## 2.15.0 - 2026-12-22

### Added

- (go-conventions) add the side file of the build and the release, and judge the lines in batches (#623)

### Fixed

- (rules) load craft:architecture before brainstorming chooses a technology (#622)
- (plugin) write a line for the project's CLAUDE.md to AGENTS.md where only AGENTS.md exists (#621)

## 2.14.0 - 2026-12-16

### Added

- (review-loop) ask for a code or a whole review of another person's pull request (#612)
- (debt) read the tests of the hotspots for hollow, stale, redundant and heavy tests (#606)

### Changed

- (plugin) correct the instruction files where they contradict or repeat other files (#611)
- (debt) record that the ponytail audit keeps the model of the session, with its measurement (#607)

### Fixed

- (plugin) read the .claude/rules/ files where the skills list the instruction files (#614)
- (review-loop) run the review of the tests on Sonnet, with its measurement (#608)
- (review-loop) check a plan against its spec on Sonnet, not on the model of the session (#605)

## 2.13.0 - 2026-12-13

### Added

- (github) add the person as a reviewer of someone else's pull request, and assign its author at the merge (#600)

### Fixed

- (product) read the roadmap, so the readers judge the direction against the milestones (#601)
- (architecture) keep a size limit out of each message and of the product reader's report (#602)

## 2.12.1 - 2026-12-11

### Fixed

- (product) keep the Checked and Got in the way lines of the points that a changed decision keeps (#595)
- (architecture) make a size check a signal, and split a file only for a new job (#593)
- (review-loop) take a report that ends with its count line as whole, with no count of its finding lines (#590)

## 2.12.0 - 2026-12-09

### Added

- (go-conventions) add the side files of concurrency and of a library, and the eval task library (#585)

### Changed

- (review-loop) measure whether a finding of a lost check is declined on a count of zero on GLM-5.4 (#588)
- (product) measure whether a take-in of a bug fix loads craft:product in ZCode on GLM-5.4 (#586)
- (plugin) record that a new user learns craft from a page and a post on the blog, with PDR 0021 (#582)

### Fixed

- (rules) give a fix that only widens or narrows the project's own check no test of that check (#587)

## 2.11.0 - 2026-12-07

### Added

- (go-conventions) add the side files of tests, HTTP and storage, and the eval task client (#578)

### Changed

- (evals) run an eval on GLM-5.4 through claude -p on Z.ai and in the ZCode CLI (#577)

## 2.10.1 - 2026-12-06

### Changed

- (github) name ZCode as the third supported host, with PDR 0020 (#575)
- (product) measure whether a report keeps a constraint from outside the code (#572)
- (product) measure the load of craft:product at a first architecture file that moves decisions into PDRs (#571)
- (front) cut the README and CONTRIBUTING to their jobs, and move each detail to its file (#567)
- (review-loop) measure the read of what the merge closes after an edit of ## Review (#569)

### Fixed

- (review-loop) run no Codex in a ZCode session (#573)
- (roadmap) mark a task ready when its own first step is the design that waits for approval (#570)
- (review-loop) send the spec readers at each design doc of brainstorming, short or full (#568)

## 2.10.0 - 2026-12-06

### Added

- (readme) add a skill that builds or fixes a repository's front on a call and before the review (#565)
- (go-conventions) add the choices of the list of pull request 2 and the side file of a program (#561)

### Changed

- (scripts) list the tree once in invariants.sh, and batch the searches of collect.sh (#557)
- (roadmap) batch the body and pull request file reads of next.sh into GraphQL queries (#556)
- (architecture) add pattern 8 and ADR 0015: a script stays fast on a large repository by fewer calls (#554)
- (research) measure craft in ZCode on GLM-5.4 from take-in to merge (#551)

### Fixed

- (roadmap) note a current goal in PRODUCT.md that names first a milestone that is not the first current one (#562)
- (architecture) report a check as no code yet in a tree with no code file (#560)
- (sessions) count a plugin defect filed from plugin-defect.md as a kept filing rule (#558)
- (github) map each citation through the merge's diff before the citations scout reads it (#555)
- (github) give the citations scout prompt as a block with its File: and Collector: lines (#546)

## 2.9.0 - 2026-12-04

### Added

- (review-loop) review with the plugin's own lens files in place of a host's review command (#512)

### Changed

- (review-loop) measure the code lens on a change that breaks a rule of the project's CLAUDE.md (#543)
- (evals) start each eval session with no MCP server and no Codex login of the runner (#537)

### Fixed

- (review-loop) leave the config of the project's own check out of Missing in the tests lens, and run no code of the project (#541)
- (rules) read plugin-defect.md at once when the person points out a skipped plugin step (#540)
- (github) keep the person's own notes private in a public repository, with their consent too (#539)
- (review-loop) list each choice of the task in the summary, with the options declined and the reason (#536)

## 2.8.0 - 2026-12-04

### Added

- (go-conventions) add the skill with the house choices, the lint gate and its eval (#525)

### Changed

- (product) record in PDR 0005 that #521 waits on #520 and a failing run (#523)

### Fixed

- (roadmap) rank the issues of every current milestone first in each track of next.sh (#519)

## 2.7.0 - 2026-11-26

### Added

- (writing) add a skill that keeps each claim of a text for readers to a line of its input (#513)

### Fixed

- (roadmap) print only the board settings that the project does not show as made (#511)

## 2.6.1 - 2026-11-25

### Changed

- (product) name M7 and M8 as the current goal in PRODUCT.md, in place of M3 (#509)
- (readme) open with the problem and six feature lines, add a social preview card (#497)
- (architecture) measure the ADR of the store task on orders that work offline (#496)
- (architecture) move the ADRs moment of the skill into adrs.md, a file beside SKILL.md (#495)

## 2.6.0 - 2026-11-24

### Added

- (plugin) rewrite a changed PDR or ADR in its own file, with a dated Updates line that keeps the old words (#486)

### Changed

- (scenarios) check the pid of the hung stub conversation, not every sleep 60 on the computer (#490)
- (adr) rewrite the narrowed points in ADR 0006 and ADR 0009, so each says what holds now (#489)

### Fixed

- (architecture) set an ADR's narrowed-by Status to accepted when the rewrite takes the point in (#491)

## 2.5.2 - 2026-11-23

### Changed

- (research) record one task done in Claude Code and in ZCode, and rows 7 to 14 (#468)

### Fixed

- (hooks) give a ZCode subagent the rules through a PreToolUse hook on its Agent tool (#483)
- (release) move one version in the Claude and Codex manifests, so an update reaches ZCode (#481)
- (review-loop) send the second reader of step 8 at the spec check of a spec with an ADR decision (#480)
- (architecture) drop the order of superpowers:brainstorming that its 7.0.2 no longer has (#479)
- (hooks) run each hook script with bash, as ZCode installs it with no executable bit (#463)

## 2.5.1 - 2026-11-19

### Changed

- (review-loop) split SKILL.md into files by moment, within the cap of a compaction (#452)
- (tests) split github_scripts_test.sh into three tests that source one harness (#450)
- (tests) split roadmap_scripts_test.sh into three tests that source one harness (#449)
- (tests) source one harness in the three tests of invariants.sh (#448)
- (research) record what ZCode does with the plugin, and the measurements that a third host needs (#446)
- (rules) move the pinned sentences of rules_test.sh into a data file (#447)
- (product) name the present goal of M3 in PRODUCT.md, without the two closed issues (#442)

### Fixed

- (github) wait 3 seconds before the read of what a pull request closes (#460)
- (github) make the watch of the merge checks last 10 minutes on macOS and in Codex (#458)
- (scenarios) give LOST only to an item whose base line is near a change of the branch (#457)
- (review-loop) run invariants.sh in the check on the final branch (#455)
- (review-loop) stop a codex exec of a skill text that runs past its time limit (#454)
- (github) cd back to the start checkout before EnterWorktree when a cd moved the session (#453)
- (github) stop saying that gh always deletes the local branch of a branch with no linked worktree (#445)
- (debt) count .jsonl, .jsonc, .log and license files as data, not code (#444)

## 2.5.0 - 2026-11-16

### Added

- (review-loop) decline a review agent's guess about a case that skill text does not name (#432)
- (rules) give an Explore subagent of Claude Code no rules (#431)
- (sessions) count for eight rules how often their text came before their moment in the local sessions (#426)

### Changed

- (github) split the side files by moment, so that each flow reads only its own (#438)
- (plugin) give the agents that edit a skill, a scenario or an eval the rules for that text (#429)
- (rules) keep only the triggers of the skills and the habits of each turn in rules.md (#423)
- (rules) record the size of each text of the plugin, and fail make check on a size that differs (#422)
- (adr) record the admission rule for an edge case and the size budgets of skill text in ADR 0009 (#421)
- (plugin) add the study of general rules against edge cases in skill text (#419)

### Fixed

- (hooks) show the number and the title of an issue that a prompt names alone (#436)
- (github) stop the take-in when the text of the task cannot be read (#435)
- (review-loop) give the review of text its own prompt, docs-lens.md, with no limit on its report (#407)

## 2.4.0 - 2026-11-13

### Added

- (github) rule out a failure whose input a check refuses before the code (#380)

### Changed

- (github) move the merge moment of SKILL.md into merge.md (#400)
- (ci, scenarios) run the rows of the text eval side by side, and cancel the run of an older push (#396)

### Fixed

- (github) ask the person to choose for a small finding in the task's module, not file it (#402)
- (github) send the words and the text of an issue into commands only by one rule (#391)
- (github) run the merge all the same as a plain gh pr merge, with no --admin (#395)
- (review-loop) push the branch in a command of its own, so a refused push stops gh pr create (#389)
- (review-loop) stop a codex exec that runs past 10 minutes in codex-review.sh (#388)
- (github) keep-open.sh refuses a Part of PR whose description closes the issue with a keyword (#386)

## 2.3.0 - 2026-11-12

### Added

- (roadmap) take the next task and the lanes from the Done when of the nearest milestone (#353)
- (architecture) correct a stale sentence of an accepted ADR in place, with a dated Updates line (#344)
- (github) title a new capability and a planned task by the work, and keep the problem title for a defect (#342)
- (github) mark the work that runs with the label in progress, not with the assignee (#329)

### Changed

- (scenarios) give product a scenario for each case of its Not covered yet list (#369)
- (scenarios) add the scenarios that a read of check.md found missing (#368)
- (scenarios) give the filing of a finding a scenario for each case of its Not covered yet list (#363)
- (scenarios) specify the flows of roadmap: the next task and the lanes, a milestone, Later, the roadmap and triage (#361)
- (scenarios) give review-loop a scenario for each case of its Not covered yet list (#358)
- (review-loop) say how to run the Playwright browser of the walk with no window (#352)
- (scenarios) give each take-in scenario a case, each case a file of its own, and record a run of each (#350)
- (scenarios) fail make check on an item that builds on a scenario name that no heading has (#346)
- (scenarios) give the pull request flow a scenario for each case of its Not covered yet list (#334)
- (scenarios) give take-in a scenario for each of the fourteen cases it did not cover (#333)
- (scenarios) read a narration as a message, so the gist items of take-in give a verdict (#319)
- (scenarios) run the text eval on each scenario row whose skill files a pull request changes (#311)
- (plugin) rewrap the paragraph of the scenarios eval in CONTRIBUTING.md (#316)
- (scenarios) give the two answer scenarios of take-in a case of two messages and a recorded run (#315)
- (scenarios) give eight single-message take-in scenarios a case and a recorded run (#314)
- (scenarios) run each case k times on a chosen model, score pass^k and stop at a cost cap (#310)
- (scenarios) add check.md, which reads the scenarios against each other, and fix what it found (#308)
- (scenarios) specify the worth report of a feature, its verdict as a question and the answer to it (#302)
- (scenarios) specify the review of a change, its rounds and the pull request after it (#301)
- (scenarios) specify the pull request, the merge, Finishing and Cleanup (#300)
- (scenarios) specify the filing of a finding outside the task (#299)
- (scenarios) give the two duplicate scenarios a case, and share one fake gh among three evals (#297)
- (scenarios) give the text eval one row for each scenario file (#295)

### Fixed

- (release) merge the release commit through a pull request and tag the merge commit (#381)
- (github) copy a duplicate's stack trace to the survivor whole, and post the comment from a file (#355)
- (github) give the squash merge an English subject when the PR title is in another language (#347)
- (scenarios) fail the text eval only on an item that two sets of runs lose, not on model noise (#335)
- (github) make the merge wait for the PR's checks, and take --admin only when the person asks (#324)

## 2.2.0 - 2026-11-10

### Added

- (sessions) count the skill text in local sessions, and cap each SKILL.md at 20,000 characters (#289)
- (rules) name each issue and milestone to the person by its title, not its number alone (#279)
- (github) give a nit outside the task a line in the final report, not an issue (#261)

### Changed

- (scenarios) read the github skill's text against the take-in scenarios on Haiku (#288)
- (scenarios) check the shape and the host words of each scenario file in make check (#272)
- (scenarios) give a When to a flow that the run starts itself (#271)

### Fixed

- (sessions) sort each command of a Bash call into a run or a read (#292)
- (architecture) ask once whether the person chooses the technologies (#287)
- (github) move into the worktree only after each take-in subagent returns (#281)
- (review-loop) check a TypeScript range against the conventions in the architecture review (#273)
- (scenarios) make four statements of the review of #234 true, and keep the settled ADR 0003
- (review-loop) find a cycle that a branch closes through several modules (#264)
- (react) look at what the other feature imports before importing from it (#263)

## 2.1.0 - 2026-11-06

### Added

- (scenarios) specify the take-in flow with no host word, and probe craft against it (#234)
- (review-loop) walk a changed screen by eye before round 1 (#223)

### Changed

- (rules) give rules.md to the session in two hook outputs, each under the cap (#256) (breaking)
- (plugin) ignore the .playwright-mcp folder that the Playwright MCP server writes (#233)
- (product) add the product store, with PDR 0001 to stay on GitHub only (#221)

### Fixed

- (rules) correct an open issue at once when the person's decision makes it false (#259)
- (release) pick the level from commit types only, as Codex asks for hook trust at each update (#258)
- (github) search the repository that collect.sh resolved, not the remote's old name (#257)
- (roadmap) run the project scope command with -h github.com, in a terminal of your own (#232)
- (github) let a session that moved into its worktree with cd remove it itself at Cleanup (#229)
- (rules) keep the conventions calls when another plugin says to reuse the pattern (#228)
- (architecture) leave out only the invariant of a line the parser cannot read (#226)
- (architecture) count only writes into the run's folder before the block of a feature start (#225)
- (github) check open issues against a merged PR's decisions, not only its citations (#224)
- (github) file a corrected plugin step at Finishing, not in SendFeedback (#222)

## 2.0.0 - 2026-11-02

### Added

- (plugin) rename the plugin to craft and the repository to craft-skills (#220) (breaking)
- (product) add a skeptic that asks whether a task is worth doing before the work (#217)
- (review-loop) let Codex read the branch at the step 4 stop of an xhigh review (#202)

### Fixed

- (architecture) let a check that cannot run stop only its own invariant (#210)
- (architecture) let a debt folder of a files check cover that folder only (#209)
- (rules) let a zero count stop nothing where there is no real source to sample (#208)
- (review-loop) run the eval in English, as its last-report checks grep English words (#207)
- (architecture) give the search for existing code to haiku, which finds the same code at a fifteenth of the cost (#204)
- (roadmap) give no triage verdict to an issue that a session works on (#203)
- (review-loop) leave round 3's defect to the person, and fix false docs before round 1 (#201)

## 1.3.0 - 2026-10-29

### Added

- (react) give the app root and each route an error boundary (#199)
- (react) let a project's consistent layout win over the folder and index rules (#198)
- (architecture, debt, review-loop) keep each rule of the instruction files and ARCHITECTURE.md in one place (#194)

## 1.2.1 - 2026-10-28

### Fixed

- (review-loop) run /security-review in a subagent, so its report does not end the turn (#188)
- (typescript) move a constant of over 15 lines to constants.ts, and name constants CONSTANT_CASE

## 1.2.0 - 2026-10-28

### Added

- (github) continue your own work on an issue, and stop taking others' issues or old branches (#181)
- (review-loop) say what the PR changed, and clean up the worktree and the branch after the merge

### Fixed

- (review-loop) judge an exit 2 of the architecture review by what the range changes (#182)
- (github) run the merge in the branch's checkout, so gh does not remove its worktree unchecked

## 1.1.0 - 2026-10-27

### Added

- (review-loop) review a branch against the architecture file and the ADRs, beside round 1 (#166)

### Changed

- (architecture) measure the skill in four arms, and compare the lens on Codex (#169)
- (hooks) check the bare number and the URL prompts as rows of the prompt table (#160)

### Fixed

- (rules) keep only the GitHub triggers in rules.md, and add the zero count's security exception (#163)
- (review-loop) keep a change to a test file off low, and rerun a round that read no file (#162)

## 1.0.0 - 2026-10-27

### Added

- (review-loop) start a round only for a defect that real use reaches
- (review-loop) give a change to documents only one round, one Codex read and no security review (#157)
- (review-loop) read a superpowers spec with Fable and Codex, and check its plan against it (#154)
- (review-loop) review the tests of the whole branch once, when the rounds end (#149)
- (debt) check the invariants of docs/ARCHITECTURE.md in step 2 (#142)
- (hooks) name a Claude Code session after the issue it takes in

### Changed

- (codex) trust the hooks again in /hooks (breaking)
- (tests) name each fixture folder after the tests that read it (#139)

### Fixed

- (github) count your own entries as busy on the duplicate, neighbour and host paths
- (hooks) keep the first part of the issue title whole in the session name (#146)
- (architecture) run each invariant at the base by the base's own Check: line in --new-since (#145)
- (hooks) name the session after a short form of the issue title (#143)

## 0.10.0 - 2026-10-26

### Added

- (github) tell the person what the issue asks before take-in goes on (#138)
- (react) give each of a component's two jobs a hook of its own (#126)
- (architecture) add the architecture skill, with checked invariants in docs/ARCHITECTURE.md (#116)

### Changed

- (architecture) run invariants.sh in make check, so a broken invariant fails CI (#136)
- (plugin) print every script's usage from its header, and name awk where a script calls it (#135)
- (github) give the reason for the shellcheck disables in collect.sh and keep-open.sh (#130)
- (plugin) add docs/ARCHITECTURE.md, with nine invariants, and point agents to it (#128)
- (roadmap) draw the triage scenario picture, and number the scenarios out of four (#111)

### Fixed

- (github) create the debt label for a debt finding, so it never gets bug or none (#137)
- (architecture) give the patterns that step 2 proposes a place in the parts of a first file (#132)
- (architecture) never close a code fence in invariants.sh that Markdown keeps open (#129)
- (github) stop take-in-check on an issue that is yours already (#124)
- (rules) take a clear fix in the task's module, smaller than the task, into its PR (#113)
- (rules) put review-loop over the superpowers review skills, and keep the per-task review (#118)

## 0.9.0 - 2026-10-26

### Added

- (roadmap) triage new issues: a verdict, a label and a milestone for each, after one approval (#110)

### Fixed

- (github) count only this repository's linked branches in worktree.sh, and stop at a fork's (#109)
- (review-loop) add a Docs item to the summary, as rules.md asks before the work is done (#107)
- (rules) tell every read-only subagent, a review one included, to file nothing (#106)

## 0.8.0 - 2026-10-25

### Added

- (review-loop) run Codex as a second reviewer once per review at xhigh (#93)

### Fixed

- (github) make a rerun of add-finding.sh after a failed comment or label add the section once (#94)
- (debt) resolve the ref to one SHA in measure.sh, so a fetch during a run cannot mix two commits (#95)

## 0.7.0 - 2026-10-25

### Added

- (github) file a defect in this plugin in its own tracker, after the person says yes (#84)

### Changed

- (release) put the scope in parentheses at the start of every changelog line (#92)
- (skill-load) run the eval checks on a recorded run in make check, and count a Bash write

### Fixed

- (review-loop) review a skill's or a prompt's text as a document, not with /code-review (#88)

## 0.6.0 - 2026-10-24

### Added

- (react, typescript) put a feature's files where they belong: a part's own files in its folder, models in models/, schemas in schemas/
- (debt) find duplicated code with jscpd on a private copy of the code files
- (roadmap) rename a milestone and set its due date with plan.sh (#67)
- (github) keep private data out of text written to a public repository
- (debt) add a skill that maps technical debt and files it as debt issues
- (review-loop, rules) add a review-loop skill that stops review rounds and ends with a summary

### Changed

- (ci, roadmap) run make check and a gitleaks scan on every pull request and push to main (#80)
- (review-loop) let the eval's step 4 stop happen, and fail a count past three rounds
- (review-loop) give the eval fixture an origin and count the security review

### Fixed

- (review-loop) go on to the pull request after the review, not stop at the security report (#83)
- (roadmap) read the M of a milestone's order in any case (#78)
- (scripts) exit non-zero when set -u stops a skill script that has an EXIT trap
- (tests) pass a test in make check only when it exits 0 with its ok line last
- (roadmap) refuse a second milestone with one `M<n>`, and stop M1 when it names two (#70)
- (roadmap) count only issues in a milestone's progress line
- (typescript) show that helpers and constants go below the primary export

## 0.5.1 - 2026-10-23

### Changed

- (react, typescript) say in the conventions READMEs that rules.md starts them before the first write (#45)
- (github, roadmap) show every scenario picture in the github and roadmap READMEs (#44)
- (plugin) give each skill a README with its pictures (#43)

### Fixed

- (typescript) show that the brace rule covers a JSX .map callback (#49)
- (rules) make subagents invoke the TypeScript and React conventions before they write (#42)
- (release) stop the release when its tag is not on the remote (#39)

## 0.5.0 - 2026-10-23

### Added

- (react) add a react-conventions skill and a typescript-conventions rule on checking items (#32)
- (roadmap) add a PM skill that plans milestones on GitHub (#35)

### Changed

- (roadmap) draw the scenario pictures for the roadmap skill (#37)
- (github) replace a private repository's name in the github fixtures and tests (#36)

### Fixed

- (github, hooks) keep LF in a Windows checkout and find bash on PATH (#34)
- (release) keep positional-argument text out of the release-notes command (#30)

## 0.4.1 - 2026-10-19

### Changed

- (release) add a changelog and publish a GitHub release from the release skill (#29)

## 0.4.0 - 2026-10-19

### Added

- (docs) draw the scenario pictures from a brief with an infographic skill (#28)
- (rules) hand the payload count and the docs sweep to a Haiku subagent (#27)
- (github) check the path:line citations in issues with a scout job (#24)
- (github) move the skill's steps with one correct result into scripts (#9)
- (github) read the tracker with a Haiku scout, add findings to open issues (#4)

### Changed

- (github) split SKILL.md into a file per moment (#12)

### Fixed

- (github) make the citations scout answer none when no issue has an entry (#26)
- (github) keep a Part of PR's issue open: remove the link GitHub adds from a linked branch (#21)
- (github) stop collect.sh's file at about 150 KB and list the bodies it leaves out (#15)
- (github) leave the bodies of label-only bug and debt issues out of the take-in file (#13)

## 0.3.0 - 2026-10-14

### Added

- (typescript) put a blank line before return (#3)
- (rules) write prose in Simplified Technical English (#2)

## 0.2.0 - 2026-10-04

### Added

- (github) take a named issue into work: close its duplicates, open a named worktree (#1)

## 0.1.0 - 2026-09-27

### Added

- (plugin) add the kalinichenko plugin for Claude Code and Codex

### Changed

- (rules) rewrap the GitHub paragraph split mid-sentence
- (codex, hooks) drop what Codex already discovers on its own
