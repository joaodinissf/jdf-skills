---
name: test-pruner
description: Audit a repository's test suites and cut the tests that give no clear, useful signal, toward a bold reduction target the user sets. Takes a static inventory first (count, cost share per suite, slowest tests, flaky history from CI), sorts candidate tests into categories, then fans out one agent per category and area to give each test a verdict (keep, merge, move down, restrict, prune, fix). An independent skeptic tries to refute every cut, then a set-level check rejects cuts that rely on other cuts. Runs nothing by default. Coverage or mutation runs are opt-in. Stops for the user to pick groups, then opens one draft pull request per group with the suite run and coverage compared before and after. Never merges. Use when asked to prune, purge, slim, cut or audit a test suite, to remove low-value, slow, flaky or redundant tests, or to make a test suite faster and higher-signal.
---

# Test pruner

*A test earns its place by the defect only it would catch.*

A test suite costs time on every run and trust on every false failure. Many
suites grow until a large part of them gives no signal: tests that cannot fail,
tests of the language or the framework, tests of what the type checker already
proves, tests that repeat other tests, tests that run on configurations where
they add nothing, slow or timer-based tests that catch nothing the fast ones
miss. This skill finds those tests and removes them in a large, decisive cut. It
keeps every test that would catch a real defect that nothing else would catch.

The shape is: take an inventory of the suites, set a bold target, sort the
candidates into categories, send a swarm of agents per category, have skeptics
try to refute each cut, check the cuts as a set, stop for the user to pick, then
finish with draft pull requests that show the drop in tests, run time and false
failures.

## Principles

1. **A test is worth only what it adds.** Judge a test against everything else
   that already checks the code: the other tests, the checks a suite runs
   around every test, the type checker, the linters and the framework's own
   tests. A correct test that only repeats those adds nothing.
2. **A test names a defect.** The deciding question for every test:
   *"Name a realistic change to the production code that would make this test
   fail, in this configuration, and that no other check would catch."* If there
   is none, prune it. If there is one but the test is expensive, restrict it,
   move it down, merge it or fix it.
3. **Cost is paid per run, signal per defect.** Count the cost as run time
   times runs, times the configurations it runs in, plus flakiness, plus
   maintenance. A test that breaks on a refactor that introduced no bug is a
   false alarm, and that is a cost.
4. **A failure gives signal only if people believe it.** A flaky test teaches
   people to rerun, and so weakens every other test. Treat flakiness as
   negative signal, not as neutral cost.
5. **Evidence ranks above argument.** In order of strength: mutation testing,
   coverage that only this test reaches, then reasoning from the code. Every
   cut states which evidence supports it, and its risk rating reflects that.
6. **The target is an anchor, not a quota.** Audit agents see the target and
   hunt hard. Skeptics never see it. If the upheld cut falls short, report the
   gap. Do not lower the bar to close it. If the upheld cut goes far past the
   target, treat that as a warning, not a success: check the verification
   before you report it.
7. **Verify the set, not only the items.** A cut that is safe alone can be
   unsafe together with another cut. Two tests can each name the other as
   cover. Check the whole removal set before you report it.
8. **Static first.** Read the code and the CI history before you run anything.
   Runs of the suite, coverage or mutation are opt-in, with a stated cost.
9. **Strong models judge, cheap models gather.** See the tier table.

## Tiers per stage

| Stage | Tier | Why |
|---|---|---|
| Inventory: list tests, CI timings, flaky history | **Cheap tier** allowed, or the orchestrator | Mechanical work. No judgement about any test. |
| Categories: the recon agent | **Top tier** | Its categories, matrices and slice plan steer every later verdict. |
| Audit: one agent per slice | **Mid tier** or top tier | The skeptics and the set-level check catch its errors, so a bold auditor costs little. |
| Verify: one skeptic per group | **Top tier**, a different model from the audit if one is available | Independence finds what the auditor's model does not see. |
| Set-level check and report | The orchestrator, on the top tier | Needs every verdict at once. |
| Apply: one agent per picked group | **Top tier** | Merges and moves write new test code. |

No cheap or small model makes a verdict or a refutation. If the user asks for a
weaker skeptic to save cost, warn that it weakens the only safeguard against
lost signal, and use it only on an explicit yes. If a tier is unavailable or out
of quota, move up, not down.

If the skeptics must share a model with the auditors, say so. What independence
remains comes from a fresh context, from not seeing the target, and from
seeing only the `defect`, `covered_by` and `target` fields of each verdict.

## Step 1: take an inventory

Static by default: this step reads files and CI history. It does not run the
suites.

1. **Read the repository's agent instructions** (`AGENTS.md`, `CLAUDE.md`,
   `CONTRIBUTING.md` or similar) and its test documentation. They can name
   tests that are required, or a test policy every later step must follow.
2. **Find every suite and how it runs.** Read the build manifests, the CI
   configuration and the scripts. A repository often has several suites at
   different levels, each with its own runner and its own services. Note the
   configurations each suite runs in, such as platforms, versions or feature
   flags. Do not assume a language, a framework or a kind of project.
3. **Count the tests.** Use the runner's list or dry-run mode, not a text
   search: loops and parameterised tests expand to many cases. List mode can
   need a full compile. Say so, and ask if it is long. If you must count from
   source, expand loops and say the count is approximate. Count case-runs too:
   cases times the configurations they run in.
4. **Find the cost.**
   - Per-test durations from CI reports when they exist.
   - Otherwise, each suite's CI job wall time, divided by its case-runs. Adjust
     per test only from what the code shows: real waits, polling, heavy setup.
   - Each suite's share of the total test time. Cost is often concentrated in
     one suite.
   - The slowest tests of each suite, if timings exist.
5. **Find the flaky history** in CI: jobs that failed and then passed on the
   same commit, reruns, quarantine or skip lists, and issues labelled flaky.
   In a repository with no retries, reruns and failure issues carry the signal.
   Name each flaky test and its failure rate.
6. **Find the evidence tools.** Look for coverage and mutation tooling that the
   repository already uses or configures. Note whether its coverage can be
   reported per test. Do not install a new framework without asking.

Write the inventory to one file in a scratch directory outside the repository.
JSON is convenient. Give agents its path, not its contents. Keep every later
working file there too. Use a directory the system does not clean: an audit can
span days.

**Gate 1: scope and target.** Show the inventory, then ask, as a structured
question when the environment has a tool for one:

- **Scope.** Recommend from the cost share: the suite that takes most of the
  time is often the only one worth auditing for run time.
- **Metric:** test count or wall time. Report count, wall time and flaky
  failures whichever metric the user picks.
- **Target.** Suggest half of the chosen metric as an anchor.
- **Evidence.** Static (the default: skeptics argue from the code), or with
  runs of coverage or mutation tooling, at a stated cost.

## Step 2: categories first

One recon agent reads the test tree, the inventory and a sample of tests from
each area. It returns:

- **Implicit checks.** Fixtures, hooks and teardown checks that assert around
  every test, for example a check that fails on any logged error. These
  change what "cannot fail" and "repeats another test" mean.
- **Configurations.** Which axes are real signal, because the code under test
  can behave differently along them, and which are not.
- **Matrices.** Tests generated over parameters or configurations. Each matrix
  is one unit for the audit and for the skeptic.
- **Categories** from the criteria below that occur in this repository, each
  with a rough count, an example test and the areas where it clusters.
- **Categories specific to this repository** that the criteria do not name.
- **A cost note** per area, where the inventory has no per-test timings.
- **A recount** of the cases, to check the inventory.
- **A slice plan:** one slice per category and area, small enough that one agent
  can read every test in it and the code those tests exercise. Tests that reach
  more code need smaller slices. A matrix stays in one slice.

Every test in scope belongs to a slice, including tests that look valuable. A
slice for "everything else" makes sure nothing is skipped.

**Gate 2: the fan-out.** From the slice plan, show a table of stages, agents
and models, with the maximum and the likely agent count. Ask about model quota
before you name a model for a wide fan-out. Offer a cap, for example one skeptic
per slice instead of one per group. If the environment has a multi-agent
workflow tool, use it only when the user has opted into multi-agent
orchestration. Otherwise run subagents in batches. Wait for the go.

### Criteria

**Prune** when the test gives no signal that is unique:

- *Cannot fail.* No assertion, an assertion on a constant, a mock asserted to
  return what it was told to return, or a check satisfied by the fixture
  whatever the code does. Look for implicit checks first: a test with no
  assertion of its own can still fail through a fixture.
- *Tests someone else's code.* The language, the standard library, the
  framework or a dependency: that a library does what its documentation says.
- *Repeats the type system.* That a field exists, that a non-nullable value is
  not null, that the code rejects a type the compiler already rejects.
- *Repeats another test.* Another test exercises the same path, in the same
  state and configuration, with assertions that include this test's
  assertions, implicit checks included. Name that test.
- *Tests dead code.* The code under test has no production caller.
- *Slow or timer-based with no unique signal.* Real sleeps, wall-clock waits
  or polling, where a faster test already catches the same defects. A time
  limit that guards a complexity property is not timer noise: see keep.
- *Pins an implementation detail.* It fails on a refactor that keeps the
  behaviour, and on no real defect: call order of internals, private state, a
  snapshot of output that nobody reads.
- *Skipped for a long time.* Disabled with no plan to enable it. Prune it, or
  mark it as fix if the defect it targets is still real.

**Restrict** a test to fewer configurations when it runs in configurations
where it adds no signal: the code it checks behaves the same in all of them.
The target names the configurations to keep. Keep every configuration where the
behaviour can differ. Before you drop one, look for a path that only it takes.

**Merge** near-identical tests into one table-driven or property test, when
together they check one rule with different inputs.

**Move down** a test whose defect sits in logic that a cheaper, lower-level test
can reach. It keeps the signal and drops the cost. If a lower-level test already
catches the defect, the verdict is prune, with that test as cover.
If the test was the only one to cross a boundary between parts, keep one case
that still crosses it.

**Fix** a test with unique signal but a defect of its own: flaky, needlessly
slow (a real sleep where a fake clock works), state that leaks into later
tests, or a name that does not match what it checks.

**Keep**, and do not prune without strong evidence of exact duplication:

- a regression test tied to a real bug or incident;
- the only test that reaches a code path;
- tests of security, authorisation, data loss, money or migrations;
- tests of a public contract or an API other code depends on;
- a performance or complexity guard: a bound on time or size for hostile or
  large input, which catches a regression to a slower algorithm;
- tests the repository's instructions mark as required.

## Step 3: audit, one agent per slice (read-only)

Each audit agent reads every test in its slice and the code those tests
exercise. Give it the target, as an anchor: tell it the suite is expected to
hold many removable tests, that its job is to find them, and that every verdict
must be honest. Then give it the deciding question from principle 2, the
criteria, and the recon's findings for its slice as hints to check, not facts.

It gives one verdict per expanded case, and one verdict per matrix: the cells
and configurations to keep, with a reason for each axis it reduces. For each
case, it returns structured output:

```
test_id      file:line:param, where param identifies the case in a loop or
             a parameterised test, and is empty otherwise
verdict      keep | merge | move_down | restrict | prune | fix
category     a criterion above, or a repository-specific category
defect       the realistic defect this test would catch, in one sentence,
             or "none unique" and why
covered_by   for prune, merge, move_down and restrict: a list of test_ids
             that already give that signal, plus any type rule or tool by
             name
cost         seconds per case-run and case-runs per CI run, and flaky yes or no
target       merge: the test_ids to merge with; move_down: where the new test
             goes; restrict: the configurations to keep
confidence   0 to 1
```

Rules to put in every audit prompt:

```
READ ONLY. Do not run builds, tests or installs. Do not write files.
Budget: <tool calls, set from the slice size>. Then answer with what you have.
Search with long flags only (--fixed-strings, --glob, --line-number):
a short flag that changes behaviour, such as rg -r (replace), does not fail,
it gives false results.
If a verdict depends on how a framework or library behaves, read its source
or documentation, or set confidence below 0.5.
Before you call a test assertion-free, check the fixtures and hooks that
run around it.
Give a verdict for every test in the slice. List any test you could not
judge, with the reason.
```

Group the results: one group per verdict, category and area. A group is the
unit the user picks and the unit of one pull request.

## Step 4: verify

### 4a: one skeptic per group

Each skeptic gets the group's tests, the code they exercise, the audit verdicts
and the inventory. It does not get the target, and it does not get the audit
agent's reasoning beyond the `defect`, `covered_by` and `target` fields. Its
task: for each cut, name a realistic defect that this test catches and that
the remaining suite would miss. For a matrix, it judges what the reduced matrix
still covers, not each cell alone.

Put this in every skeptic prompt:

```
A test is redundant only if some remaining test fails on every realistic
change this test fails on. Do not trust the auditor's claims. Read the
test, every test named in covered_by, and the production code line by line.
For a move down, name the remaining test that crosses the same boundaries
between parts. For a restrict, name any path that only a dropped configuration
takes. If a boundary or a path is left with no test, refute the cut.
```

Evidence, strongest first:

1. **Mutation**, if the user opted into runs and the repository has mutation
   tooling: run it on the code the group exercises, with the group's tests
   removed and with them present. A mutant that only the group's tests kill
   refutes the cut.
2. **Coverage**, if the user opted into runs: with per-test coverage, find lines
   that only the group's tests reach. Unique lines do not refute a cut by
   themselves, because a test can reach code without checking it, but each one
   needs an explanation.
3. **Reasoning** from the code. This is the evidence in static mode. Rate the
   risk of each cut with that in mind.

Skeptics run tools only in a scratch checkout, scoped to the group's code, and
commit nothing.

The skeptic returns, per test: `upheld`, `downgraded` (to a milder verdict:
prune to merge or restrict, merge to keep) or `refuted`, with the defect it
found, the evidence type, a risk (low, medium, high) and any `conditions` the
cut needs to stay safe. A merge is often safe only if a case stays as a row of
the merged table: "keep the empty-input row" is a condition, not a refutation.

### 4b: check the set

The orchestrator checks every surviving cut together, with a script where it
can:

1. **One change per test.** If a test has two different surviving cuts, take
   the mildest. If any cut of a test was refuted, keep the test, unless a
   milder cut was upheld. If two restricts keep different configurations, keep
   the union.
2. **No cut relies on another cut.** A prune, merge or move down needs at least
   one test in its `covered_by` that survives unchanged. If every one is also
   cut, reject the cut, and repeat until nothing changes. A pair that names each
   other as cover keeps one test.
3. **Restricted cover.** If a cut's cover is restricted to fewer
   configurations, the cut can lose signal in the dropped configurations. Send
   it, with the restriction, to one more skeptic, or rate it medium risk.
4. **Coherent matrices.** The kept cells and configurations of each matrix
   still cover every axis the recon marked as real signal.
5. **Protected tests.** Reject a prune of a test the criteria say to keep,
   unless the skeptic confirmed an exact duplicate.
6. **Conditions.** Each condition stays with its cut, through the report and
   into the apply step.

Only cuts that survive 4b go forward. If a cut changes later, verify it again.

## Step 5: report and stop

Present, without changing anything:

1. **Progress against the target.** The upheld cut as a share of the chosen
   metric, with the other two numbers next to it. Estimated times are scaled so
   the whole suite adds up to its measured CI time. Show the inputs of each
   estimate. If the cut falls short, say by how much and which categories held
   up the most tests. If it goes far past the target, say so, and say what the
   set-level check changed.
2. **The shortlist.** One row per group, ranked by risk level, then by run
   time saved: verdict, category, area, tests, case-runs, run time saved, flaky
   failures removed, evidence type and risk. List the conditions under each
   group.
3. **Fixes,** in their own list. They keep the test and change it, so they do
   not count toward the target.
4. **Refuted cuts.** Each with the defect the skeptic named. These are the
   tests the suite needs, and the list shows the skeptics did their job.
5. **Cuts the set-level check rejected or flagged,** with the reason.
6. **Unjudged tests,** if any, by slice.

An empty shortlist is a valid result. Say so plainly rather than promoting
borderline groups.

**Stop and ask.** Ask, as a structured question when the environment has a
tool for one:

1. **Which groups go ahead?** Offer every upheld group, the low-risk groups
   only, the groups that reach the target, or specific groups. Recommend one,
   with one line on why. For a first run, a few low-risk groups show that the
   apply step works in this repository before it costs much. Say that applying
   runs the affected suite before and after each change, and what that costs.
2. **One pull request per group, or combined?** Default: one per group, so
   each can be reviewed and reverted alone.
3. **Push and open draft pull requests, or local branches only?**

Wait for the answer. A vague "looks good" is not a pick.

## Step 6: apply, then finish

Each picked group gets its own isolated checkout on a new branch off the
up-to-date default branch. Its agent:

1. Re-reads the repository's agent instructions.
2. Runs the affected suite before the change, and records the result, wall
   time and coverage.
3. Makes the change. It deletes the pruned tests, restricts the restricted
   ones, writes the merged or moved tests and fixes the flaky or slow ones. It
   meets every condition the skeptic set, and stops and reports one it cannot
   meet. It also removes the helpers, fixtures, snapshot files and CI
   references that the change leaves unused. It filters restricted tests out
   before their setup runs: a skip inside a test can still pay the setup cost.
4. Runs the suite after the change. Every test that passed before and still
   exists must pass. Compares coverage: any line no longer covered must match
   a reason the skeptic accepted, or the agent stops and reports it.
5. Checks that the diff touches only the picked tests and what they alone
   used.
6. Commits atomically, signed and attributed as the repository requires, with
   a message that names the criterion.
7. If the user approved pushing, pushes and opens a **draft** pull request.
   The description has a table: tests, case-runs, wall time and coverage,
   before and after, plus the flaky tests removed and the evidence type.

If the suite needs a running service, the agent starts its own, isolated from
any other. It never uses or stops one it did not start.

**Measure the saving** on the finished change. Run the suite with and without it
on the same base commit, in the same environment, back to back. The tests that
are unchanged on both sides show the noise: if it could explain a real part of
the saving, run both sides again. Report the relative change, with the noise
next to it.

Keep going until every picked group has a draft pull request, a local branch,
or a reported blocker. Do not stop halfway to report.

**Never** merge, mark ready for review, request reviewers, or push to a branch
this run did not create.

## Report

One table: group, branch or pull request, status (`opened`, `local`,
`blocked`, `failed`), tests removed, case-runs removed, run time saved,
coverage change. Then the totals against the target, and the blocked groups
with what each needs. Clean up checkouts whose branch is pushed and clean. Keep
the others and say where they are.

## Pitfalls

- **Coverage is not checking.** A test can reach a line and assert nothing
  about it. Coverage shows where signal can be. Mutation shows where it is.
- **Implicit checks.** A fixture or hook that asserts around every test gives
  each test a signal its body does not show.
- **Order dependence.** A test can set up state that a later test relies on.
  Removing it can make the later test fail, or pass for the wrong reason. Run
  the suite in the repository's usual order and, if the runner supports it,
  in random order.
- **Hidden callers.** CI scripts, test filters, quarantine lists and
  documentation can name tests by file or name. Search for each removed name.
- **Counting cases.** One parameterised test can report as hundreds. Count
  what the runner reports, and say so when merges change the count without
  changing the run time.
- **Flakes that move.** Removing a flaky test can hide a real race in the code
  it tested. If the flake comes from the product code, not the test, the
  verdict is fix, not prune.
- **Estimates that do not add up.** Agents' per-test cost estimates can sum to
  far more than the measured time. Scale them to the measured total, and check
  your own arithmetic as hard as an agent's verdict.
- **Silent caps.** If any step bounds its work (top N, a time budget, a
  skipped suite), say what was left out.
- **Cost.** State the agent count before each fan-out. Audit and verify
  scale with the suite. Apply scales with the user's pick.
