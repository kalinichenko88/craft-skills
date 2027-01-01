# The number of lanes, with the started work in it (#648)

**Problem:** a person who runs several agent sessions at once asks "what can
I take now" or "what can run in parallel", and gets up to three more lanes
however much work already runs, so the answer gives more lanes than the
person can run.

**Touches:** `skills/roadmap/SKILL.md:86-170`, the lanes, one task and
parallel work; `skills/roadmap/scripts/next.sh` and `next.awk`, which print
the tracks and the work in progress; `skills/roadmap/scripts/read.sh`, the
records of the issues and the pull requests; PDR 0009, the decision that
changes; `docs/PRODUCT.md:36`, where the settings live;
`scenarios/roadmap/next.md` and `scenarios/TERMS.md:24`.

**Verdict:** do it. Two readers checked it on 2027-01-01.

## The numbers

- 39 kept answers of `next.sh` in real sessions, in 5 projects, from October
  2026 to 2027-01-01. In 24 of them the person had started work, and no rule
  asks the agent to name it. In 2 of them three or more lanes of the person
  ran.
- This tracker, on 2027-01-01: 6 issues with the label `in progress`, and 4
  linked branches. The 2 issues with no branch joined the work of another
  issue.
- Not measured: whether the warning makes the person finish work first.

## We decided

1. The number of lanes that run at one time is a setting: 3 by default,
   another number, or as many as the open issues allow. The agent keeps it
   when the person says it.
2. The number counts the started work of the person, so the answer offers as
   many new lanes as it leaves: with 5 and three started, two.
3. The answer names the started work first. With no lane left, it warns, and
   still gives one next lane.
4. `git config craft.lanes` holds the number. A number that the person says
   with no more words is for this repository, and "for all projects" writes
   it with `--global` and removes the number of this repository, which would
   win over it. Another repository with a number of its own keeps it. `PRODUCT.md` says so beside its rule that the instruction file
   holds the settings.

## I decided for you

1. **What a started lane is:** an open pull request of the account that `gh`
   is logged in as, or a linked branch of an issue that is assigned to that
   account. Two issues that one pull request closes are one lane. A branch and
   its pull request never count twice: GitHub takes the link off the branch
   when the pull request opens. On astral-sh/uv, on 2027-01-01, 290 of the
   500 open issues that changed last had a linked branch, and 65 of those had
   an open pull request too. None of these came from the linked branch.
2. **The label `in progress` with no branch is no lane:** an issue that joins
   the work of another one has the label and no branch. It stays in
   `== in progress`, and the answer names it. Work that the person keeps on
   the branch at hand, or on a local branch that no issue links, has no branch
   on GitHub either: it is named and not counted.
3. **A pull request that waits for a review is a lane:** its work is started
   and not finished. A stale branch is a lane too, until the person removes
   it.
4. **The line:** `next.sh` ends its section `== in progress` with one line:
   - `lanes: give 2 (3 of 5 run: #478, #531, PR #12)`
   - `lanes: full, 4 of 3 run: #478, #531, #648, #670; give 1, to start when fewer than 3 run`
   - `lanes: give each that can run (max, 1 run: #478)`
   - with no started work, `lanes: give 3 (0 of 3 run)`

   The names are the issues of the branch, or the pull request when it closes
   no open issue. With 4 of 3, the end of one lane leaves the number reached,
   so the line names the count at which the next one starts. `read.sh` reads
   the first 10 linked branches of an issue, and no issue here has more.
5. **A value that is no number above 0 and not `max`:** the script takes 3
   and says so in a `note:` line. The answer does not stop for it.
6. **With `GH_REPO` at another repository:** the setting of the checkout that
   the script runs in holds. 2 of 42 calls were of this kind.
7. **The candidates:** the overlap file holds the first five bugs and the
   first five secondary tasks today. It holds as many of each as the number
   when the number is more than 5, and all of them with `max`, so that the
   number is not cut by what the reader sees. The printed tracks show as many,
   so the agent knows their rank. 15 candidates and 6 pieces of
   started work are 81 KB here. 100 free issues, more than any tracker of the
   person has, are about 390 KB, near 100,000 tokens: within the context of
   the Haiku reader.
8. **The order of the lanes stays:** lane 1 from the main path, then the top
   bug, then the rest of the main path, the rest of the bugs, and secondary.
   Only the count of the lanes changes. A lane counts when it has a task, so
   an empty lane 1 takes no place.
9. **The pictures stay:** the default is still three.

## Ways

1. Taken: `next.sh` reads the setting, counts, and prints one line that the
   skill's text passes on. No new `gh` call: a query that runs
   already also reads the title of a pull request, for the answer.
2. The setting in the project's `CLAUDE.md` or `AGENTS.md`: a whole team
   shares the line, and the agent must pass the number to the script each
   time. The person declined it.
3. The setting of a plugin: Claude Code has one (`userConfig`), and the
   plugin manifest of Codex 0.180.0 has no such field.
4. The number at the limit stops the answer: a stale branch then blocks the
   person. The person declined it.

## Out

- The work of other people: it is shown as before and never counted.
- A step that removes a stale branch or a stale label (PDR 0007).
- Work with no issue and no pull request: GitHub does not show whose it is.
- The count over several repositories: each answer is about one.

## How we know it works

- `tests/roadmap_limit_test.sh`, on the fake tracker, seen failing first:
  no work started; 2 of 3; the limit reached; more than the limit; `max`;
  another number; a value that is no number; two issues of one pull request counted once; another
  person's issue and pull request not counted; the label alone not counted;
  the sixth bug in the overlap file with `max` and with 6.
- `next.sh` on this tracker prints the lanes that run.
- `tests/roadmap_lanes_eval.sh`, as `skills/roadmap/lanes.md` changes by one
  line.
- PDR 0009 gets the line *Revisit when*: the person sets `max`, or raises the
  number right after a warning, twice.
