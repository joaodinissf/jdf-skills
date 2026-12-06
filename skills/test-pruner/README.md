# test-pruner

*A test earns its place by the defect only it would catch.*

Audits a repository's test suites and cuts the tests that give no clear, useful
signal, toward a bold reduction target you set:

- **Inventory:** finds every suite, where it runs and what each one costs, from
  the runner's list mode and CI history. It runs nothing by default. You pick
  the scope and set the target (it suggests half, as an anchor).
- **Categories, then a swarm:** a recon agent finds the checks that run around
  every test, the configurations that matter and the parameter matrices, and
  sorts the candidates into categories. Then one agent per category and area
  gives each test a verdict: keep, merge, move down, restrict to fewer
  configurations, prune or fix.
- **Verify:** an independent skeptic, who does not see the target, tries to
  name a defect that only each cut test would catch. Then a set-level check
  rejects cuts whose cover is itself cut, and gives each test one change.
- **The stop:** a ranked shortlist with run time saved, flaky failures removed,
  risk and progress against the target. You pick the groups.
- **Apply:** one branch per picked group, with the suite run and coverage
  compared before and after, and a draft pull request if you approve pushing.

Strong models make every judgement that matters. Cheap models only gather data.
It states the agent count before each fan-out, never merges and never marks a
pull request ready.

## Install

```sh
npx skills add joaodinissf/jdf-skills -s test-pruner
```

## Background

The shape comes from Theo's video
[Your prompts should feel delusional](https://www.youtube.com/watch?v=DkNUoPbqdQ4):
one prompt with a bold target, concrete deletion criteria, categories first and
then a swarm of agents, which removed over half of a repository's unit tests in
one pull request. This skill keeps that shape and adds a skeptic per cut, a
check of the cuts as a set, a stop for the user to pick, and draft pull
requests. A first trial on a Playwright suite shaped the static default, the
restrict verdict and the set-level check.
