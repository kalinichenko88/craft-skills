# 0001 GitHub only, until another person asks for another host

- Status: accepted
- Level: project
- Date: 2026-11-02

## Updates

- 2026-12-28 #185: Title. Was: "GitHub only, until a project on another host
  needs more".
- 2026-12-28 #185: Decision. Added what serves a project on another host.
- 2026-12-28 #185: Revisit when. Was: "A real project on GitLab or Bitbucket
  needs the plugin: one of the author's, or an issue or a comment from
  another person that asks for it."
- 2026-12-28 #185: Rests on. Was: "No user of craft has a project on another
  host. On 2026-11-02, the origin of each of the author's 59 local
  repositories is on github.com. #185 has 3 comments, all by the author, and
  0 reactions."
- 2026-12-28 #185: Rests on. Was: "A GitLab copy of the github skill is about
  1,900 lines. It would follow about 7 commits a week: 35 of 123 commits
  from 2026-09-26 to 2026-11-02 touched `skills/github/`. 39 lines call
  `gh api`, 13 of them with GraphQL on GitHub's own schema."
- 2026-12-28 #185: Rests on. Was:
  "https://docs.gitlab.com/user/project/issues/related_issues/".
- 2026-12-28 #185: Rests on. Was: "Atlassian's `acli` covers Jira and
  admin."
- 2026-12-28 #185: Options considered. Was: "about 1,900 lines copied".
- 2026-12-31 #643: Links. Was: "`docs/ARCHITECTURE.md` I-6, I-7, I-8".

## Decision

We will reach the tracker and the forge only through GitHub. On GitLab or
Bitbucket, the skills that read any git repository work, and the github and
roadmap skills skip their steps and say so. craft adds no host: a project on
another host takes the steps of the github skill from a skill outside craft.
#185 waits in Later with its plan.

## Rests on

- No other person asked for craft on another host. On 2026-12-28, #185 has
  41 comments, all by the author, and 0 reactions.
- A skill outside craft can do the steps of the github skill on another
  host, with craft as it is. The author checked it on 2026-12-28. The
  source of that check is not public.
- A GitLab copy of the github skill is about 2,600 lines. It would follow
  about 5 commits a week: 38 of the 195 commits from 2026-11-03 to the merge
  of #650 touched `skills/github/`. 43 lines of the skills call `gh api`, 18
  of them with GraphQL on GitHub's own schema.
- Its tests need payloads recorded from a real GitLab project (I-7, and
  *The input comes from the source* in `craft:bug-fix`). No such project exists.
- GitLab's blocking links, which the roadmap's graph is built on, are in the
  Premium and Ultimate tiers only:
  https://docs.gitlab.com/user/work_items/linked_items/
- Bitbucket has no official CLI like `gh` or `glab`: Atlassian's `acli`
  has command groups as `jira`, `confluence` and `admin`, and none for
  Bitbucket.
  https://developer.atlassian.com/cloud/acli/reference/commands/

## Revisit when

An issue or a comment from another person asks for the plugin on a forge or
a tracker other than GitHub.

## Options considered

- Defer, and keep #185 as the record: no cost now.
- Defer, and add a README line that sends a user on another host to the
  `gitlab` plugin of Anthropic's marketplace: about an hour. Left for when
  the condition comes.
- Build the plan of #185 now: about 2,600 lines copied, and fixtures with no
  real source to record them from.
- Close #185: a later request would start from nothing.
- Revisit also when a project of the author is on another host, the
  condition until 2026-12-28: a skill outside craft does the steps of the
  github skill for such a project, so it is no reason to add a host to
  craft.
- Describe the steps that a skill for another host replaces, as a contract
  that craft keeps: an ADR, a document, and a limit on each later change of
  the github skill. No other person asked for it.

## Links

#185, ADR 0002, `docs/ARCHITECTURE.md` I-6, I-7

## Checked

- 2026-11-11 #309: the merge waits for the checks of the pull request with
  `gh pr checks`. A ruleset is a setting of a repository, or of its
  organization or enterprise, so only a rule of the plugin reaches all the
  repositories; the rule adds no host.
- 2026-12-28 #185: the author checked the condition to revisit, and the
  decision stays. On that day, GitLab's page has its blocking links in the
  Premium and Ultimate tiers only, and the page of `acli` has no command
  for Bitbucket.
