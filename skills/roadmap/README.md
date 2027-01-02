# craft:roadmap

A project manager on top of GitHub. It tells you what to take next, what can
run in parallel, and what is left to close a milestone.

![The roadmap skill: plan the roadmap, pick the next task, close a milestone](../../docs/roadmap/00-overview.webp)

## When it starts

- "What can I take now?", "What is the priority?", "What can run in
  parallel?"
- "What is left to close M1?"
- You want to plan a roadmap, put a task off to `Later`, or plan again after a
  milestone closes.
- "Triage the new issues": open issues have no label or no milestone.
- An agent needs the project's roadmap as context.

## What you get

In short: the conditions and the exceptions are in [`SKILL.md`](SKILL.md)
and the files beside it.

- **One task, and why.** The next task on the path to the nearest milestone,
  with the reason: "M1 · First demo needs it for 'a new user signs up'". The
  top bug comes beside it.
- **Lanes that do not collide.** Tasks that can run at once, and no two of
  them change the same function.
- **No more lanes than you can run.** You run three at one time by default.
  Say "I run five" or "always as many as possible", and the agent keeps it in
  `git config craft.lanes`. Your started work counts: the answer names it
  first, and warns when the number is reached (#648, a decision of the person,
  2027-01-01).
- **What is left in a milestone**, in the order of its dependencies: what is
  free, in progress or blocked, and by what.
- **A plan made with you**, from the project's documents and its open issues.
  One that adds a feature comes with one report on its worth, and your approval
  is the decision on each new feature in it. This is the person's choice, from
  #676 (ADR 0014, PDR 0027).
- **New issues triaged.** Each one that no session works on is checked against
  the code. It is closed with the reason, or gets a question for its author,
  or a label and a milestone.
- **A task put off only when you agree.** It goes into the `Later` milestone,
  unless another planned task waits on it.
- **Your yes before a write.** You approve the whole plan, or the whole list
  of the triage, once. Until then, nothing goes to GitHub.
- **A plan that cannot go stale.** It lives in GitHub, as milestones, "blocked
  by" links and sub-issues, and no file of the repository holds it. When the
  goal line of `PRODUCT.md` names first a milestone that is not the first
  current one, the agent says so.
- **A board.** A GitHub Project with saved views that show the plan.

## Each scenario step by step

### Plan the roadmap

![Plan the roadmap: you get a plan you agreed to, kept in GitHub where it cannot go stale](../../docs/roadmap/01-plan.webp)

### Pick the next task

![Pick the next task: you get the fastest path to the goal, and up to three lanes that run without conflicts](../../docs/roadmap/02-next.webp)

### Close a milestone

![Close a milestone: you get a clear path to the end of M1, and the next stage ready when it closes](../../docs/roadmap/03-close.webp)

### Triage new issues

![Triage new issues: you get every new issue checked, each open one labelled, and each confirmed one in a milestone](../../docs/roadmap/04-triage.webp)

## How it works

Scripts in `scripts/` read the plan through the GitHub API, take the path to
the goal from the issues that its `Done when` names, and rank the free tasks
on it, among bugs and the rest. In Claude Code a Haiku subagent reads the
code to find which tasks would change the same functions.

## Needs

`bash`, `git`, `awk` and `gh` 2.99 or later, authenticated against a GitHub
remote. The board also needs the `project` scope on the `gh` token. Run once
on each machine, in a terminal of your own, not through `!` in Claude Code:

```sh
gh auth refresh -h github.com -s project
```

On another host, as GitHub Enterprise Server, that host goes in place of
`github.com`.
