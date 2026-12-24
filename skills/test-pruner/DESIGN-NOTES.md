# test-pruner: design notes

Why the skill has the shape it has. Each rule answers a failure seen when the
skill was tried, or a gap in what a single agent can see. The notes give the
reason for the rule, not the project it came from.

## Verify the set, not only the items

One skeptic per group judges its cuts one at a time. It cannot see that two
tests name each other as cover, or that a cut's cover is itself being cut.
Skeptics do uphold such pairs, and they uphold two different cuts of one test.
Step 4b exists for this. It works only if `covered_by` is a list of test ids,
not free text.

## Restrict before you delete

When a suite runs in many configurations, running a test in fewer of them can
save more than deleting tests, and it loses less signal. The question is whether
the code under test can behave differently along that axis. A parameter matrix is
judged as one unit: judged cell by cell, two auditors can keep incompatible
subsets of it, and each subset looks safe alone.

A configuration can also be the only one that takes some path. That is easy to
miss, because the test's name and assertions do not mention it, so the skeptic
has to look for it.

## Move down, but keep the boundary

A test moved to a lower level still checks the logic. It no longer checks that
the parts work together. If no remaining test crosses that boundary, the suite
has lost signal although every assertion still exists somewhere.

## Verify again after a change

A cut that is edited after verification is a new cut. Late edits, such as a fix
that a review asked for, are where unverified losses enter.

## Static first

Counts come from the runner's list mode, and costs from CI history. Running the
suite, coverage or mutation is opt-in. Without per-test timings, a suite's job
time divided by its case-runs is the base estimate. Agents' own estimates do not
add up to the measured time, so the report scales them to it.

## Scope by cost share

Test time is often concentrated in one suite that holds few of the tests.
Auditing a suite that costs almost nothing per run can only save maintenance, so
gate 1 recommends the scope from the cost share.

## Implicit checks

A fixture that asserts around every test gives each test a signal its body does
not show. "Cannot fail" and "repeats another test" are judged with that check
included.

## The skeptic's question

A test is redundant only if some remaining test fails on every realistic change
this test fails on. The question makes the skeptic look for a concrete defect
instead of judging whether two tests look alike. Many merges are safe only on a
condition, so skeptics return conditions and the apply step meets them.

## Models

A mid-tier auditor is allowed because the skeptics and the set-level check
follow it: its errors are caught, and a bold auditor finds more. Skeptics stay on
the top tier, because nothing after them judges a single cut.

## Measure on equal terms

A saving measured on two different days, machines or base commits mixes the
change with everything else that differs. The unchanged tests run on both sides,
so the difference in their time is the noise of that measurement. That is a
better limit than a fixed percentage: what counts as noisy depends on how large
the saving is.

## Not yet proven

- Cuts above low risk, applied to a real suite.
- Mutation and coverage as evidence: the trials were static.
- The skeptic's question on its own: the same tests have not been judged with
  and without it.
- The rules for the apply step in a second repository.
