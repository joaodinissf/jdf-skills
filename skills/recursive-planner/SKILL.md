---
name: recursive-planner
description: Plan and carry out work too large to plan in detail up front, also called big little planning. Keep a coarse big plan in a file, write a little plan for the next batch only, get it approved, carry it out without further stops, check the result, then revise the big plan with what the batch taught — recursively, until the destination is reached. A step too big to plan concretely becomes its own big plan. Use when the user invokes /recursive-planner.
disable-model-invocation: true
---

# Recursive planner

*Plan the whole route coarsely; plan only the next batch in detail.*

A detailed plan for a large job is mostly fiction past its first step. Every
step teaches something — an API behaves differently, a file is shaped
differently, a decision turns out not to matter — and the detail written for
step five was written without it. Planning everything up front either wastes
that detail or, worse, commits to it.

This skill assumes the route is known and only its details are not. When it
is unclear whether the destination can be reached at all, or from what, use
`pathfinding-problem-solving` first to find a route.

This skill keeps two resolutions at once. The **big plan** covers the whole
route, stays coarse and lives in a file. The **little plan** covers only the next
batch and is concrete enough to carry out without asking again.

## The loop

1. **Name the destination.** One or two lines: what is true when this is done.
   If the request does not make it clear, ask before planning anything.
2. **Write the big plan**: the route as a short numbered list, each step one
   line, stated as an outcome rather than a set of edits.
3. **Write the little plan** for the next batch: the exact changes, what stays
   untouched where that could be in doubt, and how you will check the result. A
   batch is as much work as the user can judge in one reading.
4. **Get it approved.** Use plan mode where there is one and the batch changes
   code; otherwise show the list in the conversation. Do not start before a
   clear yes. If the user changes the list, show the new one.
5. **Carry out the batch, and only the batch,** without stopping to ask about
   each item. Stop early only for the reasons below.
6. **Check the result** against the little plan, by looking at the real state
   and not at whether the commands ran. Fix what missed and check again.
7. **Revise the big plan**, save it, and go back to step 3.

## When to stop inside a batch

An approval covers what was listed and nothing else. Stop and ask when:

- the work needs a change that was not on the list;
- a change cannot be undone, or reaches other people, and the list did not say
  so plainly;
- what you find contradicts what the little plan assumed.

Finish or undo the item in hand first, so that nothing is left half done.

## Revising the big plan

After each batch, look at the whole remaining route and ask what it changed:

- **A step is no longer needed** — remove it, and say why in one line.
- **A new step appeared** — add it where it belongs.
- **The order changed** — a dependency surfaced, or a risky step should come
  earlier.
- **The destination itself moved** — stop and ask the user. Do not quietly
  redraw it.

Show the changes with the next little plan, so the user approves the revision
too. This is easy to skip exactly when the last batch went smoothly.

## Recursion

A step is a **leaf** when its little plan can be written concretely in one pass:
you know what you will touch and how you will check it. When you cannot, it is
still a destination: make it a **sub-plan** with its own steps, and run the same
loop inside it. When the sub-plan reaches its destination, pop back up and revise
the parent.

Whether to recurse is a judgement, not a rule. The user can flatten a sub-plan,
split a step, or tell you to just do it.

## Several areas

When the work has parts that do not depend on each other, make each one a
top-level step with a status:

- **active** — being worked on; keep it to one;
- **waiting** — on the user or someone else; say for what;
- **paused** — say what restarts it;
- **parked** — out unless the user brings it back.

## Side questions

The user will ask about something else in the middle. Answer it. If the answer
changes the plan, record that; if it turns out to be work, add a step. Then say
where the plan stands and continue from there.

## The plan file

Agree on a place for the file; `PLAN.md` in the working folder is the default.
Do not commit it unless asked. Save it after every approval, batch and decision:
it must be enough for a new session to carry on. Read it back after saving, and
read it before planning when a session resumes.

```markdown
# <destination>

Where we stopped: <what is next, and who it waits on>

1. ~~<done step>~~ — <one-line result>
2. <current step> (active)  ← here
   2.1 ~~<done sub-step>~~ — <one-line result>
   2.2 <current sub-step>  ← here
   2.3 <coarse sub-step>
3. <coarse step> (paused: <what restarts it>)

## Decisions

<what the user decided or ruled out, one line each>
```

In the conversation, show only what the user needs now: where we are in the big
plan, what changed in it, and the little plan.

## Stopping

The work is done when the destination is true. Check it against the destination
as written, not against the plan: the plan was only ever a route there. Report
what was done, what changed from the original plan, and what was left out.

If the destination turns out to be wrong, unreachable, or not worth reaching,
stop and say so. Finishing the plan is not the goal.

## Traps

- **Detailing ahead.** Writing little plans for later steps. The whole skill
  exists to avoid this.
- **Running past the batch.** Starting on the next one because it seems obvious.
- **Vague approval.** Asking for a yes to a summary, then making changes the user
  never saw listed.
- **Assumed success.** Marking a batch done because nothing reported an error.
- **Plan as log.** Done steps that keep their full detail, until the remaining
  route is hard to see.
- **Silent scope change.** Adding steps past the destination without asking.
