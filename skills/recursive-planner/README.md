# recursive-planner

*Plan the whole route coarsely; plan only the next batch in detail.*

Big little planning: a coarse big plan for the whole route, kept in a file, and a
detailed little plan for the next batch only. You approve the exact list of
changes once, the agent carries it out and checks the result, then revises the
big plan before detailing the next batch. A step too big to plan concretely
becomes its own sub-plan, run by the same loop.

User-invoked only: `/recursive-planner <what you want done>`.

## Install

```sh
npx skills add joaodinissf/jdf-skills -s recursive-planner
```
