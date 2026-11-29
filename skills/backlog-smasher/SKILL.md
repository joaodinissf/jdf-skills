---
name: backlog-smasher
description: Find the open issues in a backlog that a coding agent can finish on its own, then, on approval, carry the chosen ones out end to end, each in its own branch and pull request. First a cheap triage pass, one agent per issue, sorts every issue into "autonomous", "needs a human" (a decision, a credential, access, a person) or "close" (already fixed, obsolete, won't fix, duplicate); then the user picks from the shortlist; then one strong agent per chosen issue implements, tests and opens a draft pull request, and an independent reviewer checks each one. Never merges and never closes issues. Use when asked to smash, burn down, sweep or triage a backlog for agent-ready work, to find "what can an agent just do", or to run issues through agents in bulk.
---

# Backlog smasher

*Sort the backlog by who must act, then let agents do the part that needs nobody.*

Most backlogs mix three kinds of issue. Some only need work: the goal is clear
and the change lives in the repository. Others need a person: a decision, an
answer, a credential, access, a meeting. And some should simply be closed: the
code already fixed them, the feature they talk about is gone, or they are
duplicates. An agent that starts on the second kind either stalls or, worse,
decides for the user; one that starts on the third does work nobody needs. This
skill separates the three cheaply, shows the user the first kind and the third,
and then works through only the issues the user picked.

It runs in two passes with a hard stop between them. The first pass changes
nothing. The second pass changes only branches and draft pull requests, and only
for the issues the user approved.

## Before anything: scope and consent

1. **Repository and tracker.** Confirm which repository, and where its issues
   live. Read the repository's agent instructions (`AGENTS.md`, `CLAUDE.md`,
   `CONTRIBUTING.md` or the like) before any agent does: they define the
   conventions every later step must follow.
2. **Which issues.** Default: every open issue. Ask whether to exclude any
   label, milestone, assignee or issue type (epics, tracking issues, questions).
   State the count.
3. **Orchestration.** Both passes fan out to many agents. If the environment
   has a multi-agent workflow tool, use it only when the user has opted into
   multi-agent orchestration; otherwise propose it with the agent count and wait.
   Without such a tool, run subagents in batches.
4. **Models.** Pick a tier per stage (see the table below) and tell the user
   which models that means here. The user can override any stage.

### Tiers per stage

Spend where judgement turns into code. Reading and sorting many issues is
wide and shallow; implementing a few is narrow and deep.

| Stage | Tier | Why |
|---|---|---|
| Collecting issues | none: the orchestrator does it | A tracker query, not a judgement. |
| Triage, one agent per issue | **Middle tier**: a capable, fast, cheap model, not the smallest | It must read code well enough to tell "fixed" from "open" and spot a hidden decision, so the smallest tier misjudges. It runs once per issue, so the top tier costs too much. |
| Shortlist and collision check | The orchestrator | Needs every verdict at once; small. |
| Implementation, one agent per picked issue | **Top tier** | The real work: changes, tests, judgement about scope. Few runs, high stakes. |
| Review, one per pull request | **Top tier**, a different model from the implementer if one is available | Independence catches what the implementer's model is blind to. |
| Fix rounds after review | Same as implementation | Same work. |

If a tier is unavailable, move up, not down: a cheaper triage that misjudges
wastes the expensive stage that follows.

## Pass 1: triage (read-only)

**Collect first, then fan out.** Fetch every issue in scope once, with title,
labels, milestone, assignees, body and comments, into one local file (JSON is
convenient). Give each triage agent the path and its issue number, not the
text: a large inline argument is fragile, and agents do not need tracker access.

**One agent per issue.** Each agent reads its issue, may read the repository
(search, file reads, history), and returns this, as structured output:

- `verdict`: `autonomous`, `needs_human` or `close`.
- `close_reason`: for `close`, one of `fixed` (the repository already does
  what the issue asks), `obsolete` (the code, feature or premise it is about is
  gone or changed), `wont_fix` (the repository's documented decisions rule it
  out), `duplicate` (another open or closed issue covers it; name it).
- `evidence`: for `close`, the commit, file and line, or issue that shows it.
- `confidence`: 0 to 1.
- `reason`: one or two sentences.
- `human_inputs`: for `needs_human`, each thing a person must provide.
- `size`: small, medium or large, for an agent.

**The rule the agents apply.**

- *Autonomous*: the goal and the acceptance criteria are clear from the issue,
  or follow plainly from the code, and the work is only code, tests and
  documentation in this repository. Typical: a bug fix, a refactor already
  decided, a missing test, a documentation fix, a dependency change already
  decided.
- *Needs a human* if any one of these is true: a product, design, legal or
  policy decision; a choice between options the issue leaves open; agreement
  between people; creating or rotating a credential or an account in an
  external service; access to production or its data; applying infrastructure
  changes to real systems; manual testing on a real device or a hosted client;
  coordinating with people; or the issue is an idea or an exploration without a
  defined outcome.
- *Close* only with evidence in the repository or the tracker: the fixing
  commit, the code that now does it, the removal of what the issue is about, a
  documented decision against it, or the duplicate. "Old" or "quiet" is not a
  reason. A close verdict is a proposal; closing is the user's call.
- When in doubt, `needs_human`. A false "autonomous" costs a wasted run and a
  pull request that decides something for the user; a false "needs human" costs
  only a line on a list.

**Rules for triage agents:** read only. No builds, no test runs, no installs,
no network, no writes to the tracker. A triage agent that "just checks" by
running code is no longer cheap and no longer safe.

## The stop: the shortlist

Present, without acting:

1. **The shortlist:** `autonomous`, sorted by confidence then size. One line
   each: number, title, size, reason.
2. **Proposed closures:** `close`, grouped by reason (fixed, obsolete, won't
   fix, duplicate), each with its evidence. The user closes them, or tells you
   which to close; a closing comment that cites the evidence helps the next
   reader.
3. **Needs a human:** grouped by what they need (decision, credential, access,
   person), with the inputs named, so the user can unblock several at once.
4. **Failed classifications**, if any, by number. An empty shortlist is a valid
   result; say so plainly rather than promoting borderline issues.

Then check the shortlist for **collisions**: issues likely to touch the same
files, or one that depends on another. Propose an order, or a merge of two
issues into one pull request only if they are one change.

**Stop here and ask.** The triage ends with a question to the user, never
with execution. Ask, as a structured question when the environment has a tool
for one (multiple choice, multi-select), so the answer is one click:

1. **Which issues go to pass 2?** Offer ready-made picks plus a free choice:
   - the whole shortlist;
   - the small ones only;
   - the top N by confidence (name N and the issues it covers);
   - specific issues (the user lists numbers).

   Give a recommendation first, with one line on why: for a first run, a few
   small, independent issues show whether the execution pass works in this
   repository before it costs much.
2. **Which proposed closures to act on?** All, none, or specific ones; and
   whether you close them (with a comment citing the evidence) or the user
   does.
3. **Anything to unblock now?** If one answer from the user would move a
   "needs a human" issue to "autonomous" (a choice between two options the
   issue names, say), offer to ask those questions next.

Wait for the answers. Silence, a reply about something else, or a vague
"looks good" is not a pick: ask again, naming the default you would take. A
pick is per issue; "the shortlist" is a pick of exactly the issues listed.

## Pass 2: execution (one strong agent per approved issue)

Each approved issue gets its own isolated checkout (a git worktree or the
workflow tool's isolation) on a new branch off the up-to-date default branch.
Its agent:

1. Re-reads the issue and the repository's agent instructions. If the work
   turns out to need a human after all, it stops and returns `blocked` with the
   inputs needed. It never decides on the user's behalf.
2. Implements the change in the repository's conventions: smallest coherent
   change, tests that fail before and pass after where the change is
   behavioural, documentation the change makes stale.
3. Runs the repository's own checks for the parts it touched (formatting,
   lint, type checks, unit tests). It reports what it ran and the result,
   including anything it could not run.
4. Commits atomically with a message that says why, signed and attributed as
   the repository requires.
5. Pushes the branch and opens a **draft** pull request that references the
   issue with the tracker's closing keyword, with a description in the
   repository's format. Pushing and opening pull requests is part of the
   approval for this pass; ask first if the user approved only local work.

Then an **independent reviewer agent** per pull request, given the diff and the
issue, not the implementer's reasoning, looks for bugs, for scope creep beyond
the issue, and for decisions the implementer took that the issue did not
settle. Findings go back to the implementer for at most two rounds. What is
still open after that is reported, not hidden.

**Never** merge, mark ready for review, request human reviewers, close or
re-label issues, or push to a branch the pass did not create. Those are the
user's.

## Report

One table: issue, pull request, status (`opened`, `blocked`, `failed`),
checks run and their result, and open reviewer findings. Then the blocked
issues with what each needs, so they join the "needs a human" list. Clean up
any checkout whose branch is pushed and clean; keep the ones with unpushed work
and say where they are.

## Pitfalls

- **Stale snapshot.** The triage file is a snapshot. If time passes before
  pass 2, re-read each approved issue for new comments before starting it.
- **Duplicates across issues.** Two issues can describe one bug. Pass 2 agents
  working in parallel would fix it twice. The collision check exists for this.
- **Silent caps.** If any pass bounds its work (top N, one retry), say what was
  left out and why.
- **Cost.** State the agent count before each pass. Triage is cheap per issue
  but scales with the backlog; execution is expensive per issue and should
  scale with the user's pick, not the backlog.
