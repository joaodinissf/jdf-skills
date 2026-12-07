# test-pruner: design notes

Why the skill has the shape it has. The evidence comes from two runs: a static
audit of a 234-case Playwright suite, and a seeded check on a 62-test unit
slice. In the seeded slice, the redundant and the unique tests were known in
advance.

## Verify the set, not only the items

One skeptic per group judges its cuts one at a time. It cannot see that two
tests name each other as cover, or that a cut's cover is itself being cut. In
the Playwright audit the skeptics upheld 98% of cuts, including a circular
pair. 43 tests had two different upheld cuts. Step 4b exists for this. It works
only if `covered_by` is a list of test ids, not free text.

## Restrict is the largest lever on slow suites

Most of the Playwright saving came from running tests on fewer configurations,
not from deleting them. Browser engine can be real signal (security policy,
cookies). Viewport within one engine usually is not. A parameter matrix is
judged as one unit. Judged cell by cell, two auditors kept incompatible subsets
of one matrix, and each subset was upheld alone.

## Static first

Counts come from the runner's list mode, and costs from CI history. Running the
suite, coverage or mutation is opt-in. Without per-test timings, a suite's job
time divided by its case-runs is the base estimate. Agents' own estimates summed
to twice the measured time, so the report scales them to the measured total.

## Scope by cost share

In the audited repository, one suite took about 90% of the CI test time and
held about 8% of the tests. The unit suites ran in seconds. Auditing a suite
that costs nothing per run can only save maintenance, so gate 1 recommends
scope from the cost share.

## Implicit checks

A fixture that fails a test on any console error gives every test a signal its
body does not show. "Cannot fail" and "repeats another test" are judged with
that check included.

## The skeptic's question

The seeded check used this rule: a test is redundant only if some remaining
test fails on every realistic change this test fails on. With it, the skeptics
upheld all 11 planted redundancies. They kept all 9 planted unique tests, each
confirmed unique by mutation. They refuted two real prunes: a quoted-attribute
case and a time bound that guards against a quadratic scan. Several merges were
safe only on a condition ("keep the h3 row"), so skeptics return conditions and
the apply step meets them.

It is not known how much of that came from the rule and how much from the
slice: small, pure functions, easy to reason about. To separate them, run the
same seeded slice with and without the rule.

## Models

In the Playwright audit, Sonnet auditors found more of the cuts that held up
than Opus auditors (recall 76% against 67%), at about the same precision.
Lenient skeptics inflate both numbers. The skill allows a mid-tier auditor
because the skeptics and the set-level check follow it. Skeptics stay on the
top tier.

## Not yet proven

- The apply step: no group has been applied.
- Mutation and coverage evidence: both runs were static.
- The set-level check on a real cut set, written as a script before the run.
