# test-pruner

*A test earns its place by the defect only it would catch.*

Audits a repository's test suites and cuts the tests that give no clear, useful
signal, toward a bold reduction target you set:

- **Measure:** finds every suite and how it runs, then counts the tests and
  measures run time, the slowest tests and flaky history from CI. You set the
  target (it suggests half the suite).
- **Categories, then a swarm:** a recon agent sorts the candidates into
  categories (tests that cannot fail, tests of the framework, tests the types
  already prove, duplicates, slow or timer-based tests with no unique signal).
  Then one strong agent per category and area gives each test a verdict: keep,
  merge, move down, prune or fix.
- **Verify:** an independent skeptic, who does not see the target, tries to
  name a defect that only each cut test would catch. It uses the repository's
  own mutation or coverage tooling when it exists.
- **The stop:** a ranked shortlist with run time saved, flaky failures removed,
  risk and progress against the target. You pick the groups.
- **Apply:** one branch and one draft pull request per picked group, with the
  suite run and coverage compared before and after.

Strong models make every verdict. Cheap models only gather data. It never
merges and never marks a pull request ready.

## Install

```sh
npx skills add joaodinissf/jdf-skills -s test-pruner
```

## Background

The shape comes from Theo's video
[Your prompts should feel delusional](https://www.youtube.com/watch?v=DkNUoPbqdQ4):
one prompt with a bold target, concrete deletion criteria, categories first and
then a swarm of agents, which removed over half of a repository's unit tests in
one pull request. This skill keeps that shape and adds a skeptic per cut, a stop
for the user to pick, and draft pull requests.
