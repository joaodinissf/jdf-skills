---
name: test-pruner
description: Audit a repository's test suites and cut the tests that give no clear, useful signal, toward a bold reduction target the user sets. Measures the suites first (count, run time, slowest tests, flaky history), sorts candidate tests into categories, then fans out one strong agent per category and area to give each test a verdict (keep, merge, move down, prune, fix). An independent skeptic tries to refute every prune and merge, with the repository's own coverage or mutation tooling when it exists. Stops for the user to pick groups, then opens one draft pull request per group with the suite run and coverage compared before and after. Never merges. Use when asked to prune, purge, slim, cut or audit a test suite, to remove low-value, slow, flaky or redundant tests, or to make a test suite faster and higher-signal.
---

# Test pruner

*A test earns its place by the defect only it would catch.*

A test suite costs time on every run and trust on every false failure. Many
suites grow until a large part of them gives no signal: tests that cannot fail,
tests of the language or the framework, tests of what the type checker already
proves, tests that repeat other tests, slow or timer-based tests that catch
nothing the fast ones miss. This skill finds those tests and removes them in a
large, decisive cut. It keeps every test that would catch a real defect that
nothing else would catch.

The shape is: measure the suite, set a bold target, sort the candidates into
categories, send a swarm of agents per category, have skeptics try to refute
each cut, stop for the user to pick, then finish with draft pull requests that
show the drop in tests, run time and false failures.

## Principles

1. **A test is worth only what it adds.** Judge a test against everything else
   that already checks the code: the other tests, the type checker, the linters
   and the framework's own tests. A correct test that only repeats those adds
   nothing.
2. **A test names a defect.** The deciding question for every test:
   *"Name a realistic change to the production code that would make this test
   fail, and that no other check would catch."* If there is none, prune it. If
   there is one but the test is expensive, move it down, merge it or fix it.
3. **Cost is paid per run, signal per defect.** Count the cost as run time
   times runs, plus flakiness, plus maintenance. A test that breaks on a
   refactor that introduced no bug is a false alarm, and that is a cost.
4. **A failure gives signal only if people believe it.** A flaky test teaches
   people to rerun, and so weakens every other test. Treat flakiness as
   negative signal, not as neutral cost.
5. **Evidence ranks above argument.** In order of strength: mutation testing,
   coverage that only this test reaches, then reasoning plus a before and after
   run. Every cut states which evidence supports it.
6. **The target drives the search, not the verdicts.** Audit agents see the
   target and hunt hard. Skeptics never see it. If the upheld cut falls short
   of the target, report the gap. Do not lower the bar to close it.
7. **Strong models judge, cheap models gather.** See the tier table.

## Tiers per stage

| Stage | Tier | Why |
|---|---|---|
| Measure: list tests, collect run times, flaky history, coverage | **Cheap tier** allowed, or the orchestrator | Mechanical work. No judgement about any test. |
| Categories: the recon agent | **Top tier** | Its categories steer every later verdict. |
| Audit: one agent per slice | **Top tier** | Each verdict is a judgement about lost signal. A cheap verdict either keeps the noise or removes a real guard. |
| Verify: one skeptic per group | **Top tier**, a different model from the audit if one is available | Independence finds what the auditor's model does not see. |
| Shortlist and report | The orchestrator, on the top tier | Needs every verdict at once. |
| Apply: one agent per picked group | **Top tier** | Merges and moves write new test code. |

No cheap or small model makes a keep, prune, merge, move or fix verdict, or a
refutation of one. If the user asks for a weaker judge to save cost, warn that
it weakens the only safeguard against lost signal, and use it only on an
explicit yes. If a tier is unavailable, move up, not down.

## Step 1: frame the problem with real numbers

1. **Read the repository's agent instructions** (`AGENTS.md`, `CLAUDE.md`,
   `CONTRIBUTING.md` or similar) and its test documentation. They can name
   tests that are required, or a test policy every later step must follow.
2. **Find every suite and how it runs.** Read the build manifests, the CI
   configuration and the scripts. A repository often has several suites
   (unit, integration, end-to-end, browser), each with its own runner and
   its own services. Do not assume a framework.
3. **Measure each suite.**
   - Test count: from the runner's list or dry-run mode, not from a text
     search.
   - Wall time and per-test time: from a full run with per-test durations, or
     from CI's timing reports. If a full run needs services or takes long, ask
     before running it.
   - Slowest tests: the top 20 per suite, and the share of the wall time they
     take.
   - Flaky history: from CI when available. Look for jobs that failed and then
     passed on the same commit, reruns, quarantine or skip lists, and issues
     labelled flaky. Name each flaky test and its failure rate.
4. **Find the evidence tools.** Look for coverage and mutation tooling that the
   repository already uses or configures. Note whether its coverage can be
   reported per test. Do not install a new framework without asking.
5. **Set the target with the user.** Show the numbers, then ask for a target and
   a metric: test count or suite wall time. Suggest half the suite as the
   default. Report all three numbers (count, wall time, flaky failures)
   whichever metric the user picks.
6. **Propose the run.** Name the suites in scope, the slice plan (see step 2),
   the agent count for each stage and the models. If the environment has a
   multi-agent workflow tool, use it only when the user has opted into
   multi-agent orchestration. Otherwise propose it with the agent count and
   wait. Without such a tool, run subagents in batches.

Write the measurements to one local file (JSON is convenient). Give agents its
path, not its contents.

## Step 2: categories first

One recon agent reads the test tree, the measurements and a sample of tests
from each area. It returns:

- the categories from the criteria below that occur in this repository, each
  with a rough count, an example test and the areas where it clusters;
- categories specific to this repository that the criteria do not name;
- a slice plan: one slice per category and area, sized so that one agent can
  read every test in it (about 50 to 150 tests, fewer for long end-to-end
  tests).

Every test in scope belongs to a slice, including tests that look valuable. A
slice for "everything else" makes sure nothing is skipped.

### Criteria

**Prune** when the test gives no signal that is unique:

- *Cannot fail.* No assertion, an assertion on a constant, a mock asserted to
  return what it was told to return, or a check satisfied by the fixture
  whatever the code does.
- *Tests someone else's code.* The language, the standard library, the
  framework or a dependency: basic DOM behaviour, that a serializer
  round-trips derived code, that the database stores a row.
- *Repeats the type system.* That a field exists, that a non-nullable value is
  not null, that the code rejects a type the compiler already rejects.
- *Repeats another test.* Another test exercises the same path with assertions
  that include this test's assertions. Name that test.
- *Tests dead code.* The code under test has no production caller.
- *Slow or timer-based with no unique signal.* Real sleeps, wall-clock waits
  or polling, where a faster test already catches the same defects.
- *Pins an implementation detail.* It fails on a refactor that keeps the
  behaviour, and on no real defect: call order of internals, private state, a
  snapshot of output that nobody reads.
- *Skipped for a long time.* Disabled with no plan to enable it. Prune it, or
  mark it as fix if the defect it targets is still real.

**Merge** near-identical tests into one table-driven or property test, when
together they check one rule with different inputs.

**Move down** an integration or end-to-end test whose defect sits in logic a
unit test can reach. It keeps the signal and drops the cost.

**Fix** a test with unique signal but a defect of its own: flaky, needlessly
slow (a real sleep where a fake clock works), or a name that does not match
what it checks.

**Keep**, and do not prune without strong evidence of exact duplication:

- a regression test tied to a real bug or incident;
- the only test that reaches a code path;
- tests of security, authorisation, data loss, money or migrations;
- tests of a public contract or an API other code depends on;
- tests the repository's instructions mark as required.

## Step 3: audit, one agent per slice (read-only)

Each audit agent reads every test in its slice and the code those tests
exercise. Give it the target: tell it the suite is expected to hold many
removable tests and that its job is to find them. Then give it the deciding
question from principle 2 and the criteria.

For each test, it returns structured output:

```
test_id      the identifier the runner prints (file and name)
file, line
verdict      keep | merge | move_down | prune | fix
category     a criterion above, or a repository-specific category
defect       the realistic defect this test would catch, in one sentence,
             or "none unique" and why
covered_by   for prune and merge: the tests, type rule or tool that already
             give that signal
cost         seconds per run (from the measurements), and flaky yes or no
target       for merge: the tests to merge with; for move_down: where the
             new test goes
confidence   0 to 1
```

Rules to put in every audit prompt:

```
READ ONLY. Do not run builds, tests or installs. Do not write files.
Budget: about 30 tool calls per 50 tests. Then answer with what you have.
Search with long flags only (--fixed-strings, --glob, --line-number):
a short flag that changes behaviour, such as rg -r (replace), does not fail,
it gives false results.
If a verdict depends on how a framework or library behaves, read its source
or documentation, or set confidence below 0.5.
Give a verdict for every test in the slice. List any test you could not
judge, with the reason.
```

Group the results: one group per verdict, category and area. A group is the
unit the user picks and the unit of one pull request.

## Step 4: verify, one skeptic per group

Each skeptic gets the group's tests, the code they exercise, the audit
verdicts and the measurements. It does not get the target, and it does not get
the audit agent's reasoning beyond the `defect` and `covered_by` fields. Its
task: for each prune, merge or move, name a realistic defect that this test
catches and that the remaining suite would miss.

Evidence, strongest first:

1. **Mutation.** If the repository has mutation tooling, run it on the code
   the group exercises, with the group's tests removed and with them present.
   A mutant that only the group's tests kill refutes the prune.
2. **Coverage.** With per-test coverage, find lines that only the group's
   tests reach. Unique lines do not refute a prune by themselves, because a
   test can reach code without checking it, but each one needs an explanation.
   Without per-test coverage, compare total coverage with and without the
   group.
3. **Reasoning plus a run.** Without such tools, argue from the code, then
   run the suite without the group in a scratch checkout and confirm it
   passes.

Skeptics run tools only in a scratch checkout, scoped to the group's code, and
commit nothing. Gather the baseline coverage once in step 1 and share it,
instead of running it per skeptic.

The skeptic returns, per test: `upheld`, `downgraded` (to a milder verdict, for
example prune to merge, or merge to keep) or `refuted`, with the defect it
found and the evidence type. Only upheld and downgraded verdicts go forward.

## Step 5: report and stop

Present, without changing anything:

1. **Progress against the target.** The upheld cut as a share of the chosen
   metric, with the other two numbers next to it. If it falls short, say by
   how much and which categories held up the most tests.
2. **The shortlist.** One row per group, ranked by run time saved per unit of
   risk: verdict, category, area, tests, lines, run time saved, flaky failures
   removed, evidence type and risk (low, medium, high).
3. **Refuted cuts.** Each with the defect the skeptic named. These are the
   tests the suite needs, and the list shows the skeptics did their job.
4. **Unjudged tests,** if any, by slice.

An empty shortlist is a valid result. Say so plainly rather than promoting
borderline groups.

**Stop and ask.** Ask, as a structured question when the environment has a
tool for one:

1. **Which groups go ahead?** Offer every upheld group, the low-risk groups
   only, the groups that reach the target, or specific groups. Recommend one, with one
   line on why. For a first run, a few low-risk groups show that the apply
   step works in this repository before it costs much.
2. **One pull request per group, or combined?** Default: one per group, so
   each can be reviewed and reverted alone.

Wait for the answer. A vague "looks good" is not a pick.

## Step 6: apply, then finish

Each picked group gets its own isolated checkout on a new branch off the
up-to-date default branch. Its agent:

1. Re-reads the repository's agent instructions.
2. Runs the affected suite before the change, and records the result, wall
   time and coverage.
3. Makes the change. It deletes the pruned tests, writes the merged or moved
   tests and fixes the flaky or slow ones. It also removes the helpers,
   fixtures, snapshot files and CI references that the change leaves unused.
4. Runs the suite after the change. Every test that passed before and still
   exists must pass. Compares coverage: any line no longer covered must match
   a reason the skeptic accepted, or the agent stops and reports it.
5. Checks that the diff touches only the picked tests and what they alone
   used.
6. Commits atomically, signed and attributed as the repository requires, with
   a message that names the criterion.
7. Pushes and opens a **draft** pull request. The description has a table:
   tests, lines, wall time and coverage, before and after, plus the flaky
   tests removed and the evidence type. Pushing and opening pull requests is
   part of the user's pick. Ask first if the user approved only local work.

Keep going until every picked group has a draft pull request or a reported
blocker. Do not stop halfway to report.

**Never** merge, mark ready for review, request reviewers, or push to a branch
this run did not create.

## Report

One table: group, pull request, status (`opened`, `blocked`, `failed`), tests
removed, run time saved, coverage change. Then the totals against the target,
and the blocked groups with what each needs. Clean up checkouts whose branch is
pushed and clean. Keep the others and say where they are.

## Pitfalls

- **Coverage is not checking.** A test can reach a line and assert nothing
  about it. Coverage shows where signal can be. Mutation shows where it is.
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
- **Silent caps.** If any step bounds its work (top N, a time budget, a
  skipped suite), say what was left out.
- **Cost.** State the agent count before each fan-out. Audit and verify
  scale with the suite. Apply scales with the user's pick.
