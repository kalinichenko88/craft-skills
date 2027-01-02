# 0027 The worth check of a feature goes as deep as its decision is open

- Status: accepted
- Level: feature
- Date: 2027-01-02

## Decision

We will check the worth of a feature in full, with the two readers, where the
decision to build it is still open, and lightly where it is made:

1. With no decision of the person and no worth report in the issue, or with no
   issue yet: the full depth, before the issue of the feature is filed or else
   before its work starts. The report and the answer go into the issue. An
   issue that an agent files for a finding, or that the person wants filed as
   it is, gets its check when its work starts, and not when it is filed.
2. With a decision in the issue, or a report that says `do it` or that the
   person answered: the light depth, only on what came
   after it and on what the decision rests on. With nothing new, no check. The
   report stops the work only when it names what changed.
3. An issue of another person with neither: one question, whether it is decided
   to build this. Yes gives rule 2, no gives rule 1, and nobody to answer
   gives rule 1.
4. A plan of `craft:roadmap` that adds a feature: one full check of the whole
   plan before its approval. The approval is the decision on each new feature.

Until this decision, each feature start got the full depth, and a report in the
issue stopped each later check, at any age.

## Rests on

- The person's decision on #676, 2027-01-02: a described issue is most often
  decided before, and what came after it can speak against it; the hard check
  belongs before the issue is filed; an agent files what looked needed on that
  day.
- The measure of #676. On 10 past feature starts, the verdict of the light
  report is the recorded one of the full depth in 21 of 30 runs. On the 7 tasks
  with a difference, a new full report gave the recorded verdict in 15 of 21
  runs and the light one in 12 of 21, and of the 20 points that a decision used,
  the full depth gave 17 in full at least once and the light one 11. A full
  report cost $1.92 and a Codex run, a light one $0.68.
- Of 138 feature issues that a pull request closed, 33 name a decision of the
  person, and 2 hold a worth report (a text match over the closed issues of this
  repository, 2027-01-02). 45 waited three
  days or more for their pull request. Of those over 14 days, the median is 98
  other pull requests merged in between.
- #254: an input of two days later took the recorded decision of an issue back,
  and the work built what it asked for.
- It is no saving: the two readers of #676 put 100 features at about $208 to
  $219, against $192 before.
- The measure of the text on 2027-01-02, one short session of Opus 5.6 in Claude
  Code for each run, on a small app with a fake tracker. An issue whose
  decision a later letter of the client takes back: 10 of 10 name the letter
  and wait, with no file changed. The same issue, with a letter about an
  invoice: 9 of 10 say that nothing changed and start with no panel, and one
  session ended before its check. An issue with no decision: 5 of 5 send the
  panel. A request for an issue for a feature: 6 of 6 send the panel before the
  issue. The question of rule 3 and the check of a plan have no run (ADR 0014).

## Revisit when

The light check stops decided work twice and the person answers both times that
nothing changed; or work on a decided issue builds what a later input took back,
with no word of it.

## Options considered

- Two rules by the decision in the issue and by what came after it: chosen.
- The day of the issue as the sign that no check is due: an input of the same
  day is missed, and the median feature issue that got its pull request within
  a day had 3 others merged in between.
- The full depth at each feature start, as before: it weighs again what the
  person decided, and an old report hides what changed.
- The light depth at each feature start: it gave no run with the way that was
  built for #465 and for #417.
- The full depth when an agent files a finding: it pays for issues that nobody
  takes.
- For a plan, a full check of each feature, or none: about $20 for ten
  features, or an approval with no check.

## Links

#676, #254, #604, PDR 0024, ADR 0014,
[`docs/craft/specs/2027-01-02-worth-check-by-who-decided.md`](../craft/specs/2027-01-02-worth-check-by-who-decided.md),
*Who decided* in `skills/product/SKILL.md`, step 3 of
`skills/roadmap/planning.md`
