# backlog-smasher

*Sort the backlog by who must act, then let agents do the part that needs nobody.*

Finds the open issues a coding agent can finish on its own, and carries out the
ones you pick:

- **Triage (read-only):** one cheap agent per issue sorts it into
  "autonomous", "needs a human" (naming what the human must provide: a
  decision, a credential, access, a person) or "close" (already fixed,
  obsolete, won't fix or duplicate, with the evidence).
- **The stop:** you get a shortlist of autonomous issues, checked for
  collisions, and the proposed closures. You pick which issues go ahead and
  which to close.
- **Execution:** one strong agent per picked issue implements it in its own
  branch, runs the repository's checks and opens a draft pull request. An
  independent reviewer agent checks each one.

It never merges, never marks a pull request ready, and never closes or
re-labels issues.

## Install

```sh
npx skills add joaodinissf/jdf-skills -s backlog-smasher
```
