---
name: review-flow
description: Run label-routed pull-request review between coding agents on GitHub. One agent implements, a different model reviews, and an orchestrator keeps labels, merges and releases in order; three labels (review:requested, review:approved, review:changes-requested) carry the state. Modes set up a repository, or make this agent the implementer, the reviewer or the orchestrator, polling for its work. By default the reviewer and the orchestrator act only on the invoking user's own pull requests. Use when the user invokes /review-flow, asks an agent to act as implementer, reviewer or orchestrator for a repository, or asks to set up agent review labels.
disable-model-invocation: true
argument-hint: "<setup|implement|review|orchestrate> [owner/repo] [pr=<n>] [authors=mine|all|<login,...>] [every=5m] [for=3h] [post|draft] [others=draft|post]"
---

# Review flow

*The labels say whose turn it is. The models keep each other honest.*

Several agents work on one repository. One writes a pull request, another
model reviews it and publishes the review on GitHub, and a human merges. They
do not talk to each other directly. The pull request's review label says whose
turn it is, and every agent polls for the labels that concern it. The human is
the merge gate, not an editor of the review.

## Arguments

`/review-flow <mode> [owner/repo] [options]`

- **mode:** `setup`, `implement`, `review` or `orchestrate`.
- **owner/repo:** the GitHub repository. Default: the current checkout's
  `origin`.
- **pr=<n>:** limit the work to one pull request (repeatable). Naming a pull
  request also brings it into scope when someone else wrote it.
- **authors=<scope>:** whose pull requests the reviewer and the orchestrator
  act on. `mine` (the default) is the account `gh` is signed in as; `all` is
  everyone; a comma-separated list names GitHub logins.
- **every=<interval>:** the polling interval. Default `5m`.
- **for=<duration>:** how long to keep polling. Defaults: reviewer `3h`,
  implementer `2h` per pull request, orchestrator `3h`.
- **post** or **draft:** whether the reviewer publishes on GitHub directly
  (`post`, the default) or holds the text for the human first (`draft`).
  `draft` is opt-in: without it, reviews on your own pull requests publish
  without asking.
- **others=<draft|post>:** the same choice for pull requests someone else
  wrote. `draft` (the default) shows you the review and posts it only after
  your OK; `post` posts it like your own. This default applies only to other
  authors, never to your own pull requests.

If `<mode>` (`setup`, `implement`, `review` or `orchestrate`) is missing, ask
for it. Never guess a role. Every other option already has a default — do not
ask for `post` versus `draft`.

## The labels

| Label | Colour | Meaning |
|---|---|---|
| `review:requested` | `#FBCA04` | Ready for a first review or a new round; replaces any previous review state. |
| `review:approved` | `#0E8A16` | Current head approved by review; CI and human merge gates still apply. |
| `review:changes-requested` | `#D93F0B` | Latest review has unresolved findings; re-request review after addressing them. |

Rules that every mode follows:

1. **One review label at a time.** Every change sets one label and removes the
   other two in the same call. Use `scripts/labels.sh`; it does this.
2. **A verdict belongs to a head.** A push makes the old verdict stale, so the
   implementer re-requests review after every push.
3. **Merged or closed pull requests carry no review label.** Whoever merges or
   closes removes it at once; the orchestrator sweeps for leftovers.
4. **Labels are for agents. GitHub's ready state is for humans.** Only the
   human moves a draft to ready. Never undo the human's change.
5. **The reviewer is never the implementer's model.** Check `Assisted-by:` lines
   in commits and on GitHub before reviewing; see [review](#review).
6. **Nothing merges without a clean approval at the current head and the
   human's explicit OK** for that pull request, given at that moment.
7. **Only the user's own pull requests, unless told otherwise.** The reviewer
   and the orchestrator act on pull requests authored by the signed-in `gh`
   account. Others' pull requests come into scope only through `authors=` or
   `pr=`. Out of scope, do not review, label or propose them; mention one the
   first time you see it with a review label, then leave it. In scope, a
   review of someone else's pull request follows `others=`, not `post`.

`scripts/labels.sh` takes `setup`, `request`, `verdict`, `clear` and `sweep`.
Run it with no arguments for usage.

## Attribution

Agents disclose their work with the `Assisted-by:` trailer, the convention of
the Linux kernel and Fedora. It names the tool and keeps the human as the
author:

```text
Assisted-by: <agent>:<model>
```

For example `Assisted-by: Claude:claude-fable-5-2` or
`Assisted-by: Codex:gpt-5.4`. Use the exact model identifier when you know
it, otherwise the agent name alone.

- **Commits** end with the trailer, in the trailer block with any
  `Signed-off-by:` line. An agent never adds `Signed-off-by:` itself. Do not
  add `Co-Authored-By:` for the agent, unless the repository's own
  instructions require it.
- **Everything else an agent writes on GitHub** (descriptions, comments,
  reviews) ends with the same line, on its own line after a blank line.

Text on GitHub must stand on its own: no references to chat, sessions, local
files or other agents' private notes.

## Polling

The reviewer and the orchestrator are watchers: started once, they keep
checking until their time runs out. The implementer watches only the pull
requests it labelled.

Use the host's own scheduler when it has one (for example `/loop`,
`ScheduleWakeup` or a cron tool). Otherwise run a shell loop with `sleep` in
the background and read its output when it ends. Each tick:

1. Query GitHub for the work that concerns you (below).
2. Do it, or note that there is none.
3. Report one line per tick: the time, what you found, what you did.

A quiet tick costs one query; do not start other work to fill it. Stop when
`for` runs out, when there is nothing left to watch, or when the human says
so. At the end, report what you did and what is still open.

When a tick fails (network, authentication, rate limit), report it and retry
on the next tick. After three failures in a row, stop and tell the human.
Never present a degraded run as a result.

## setup

1. Check access: `gh auth status` and `gh repo view <owner/repo>`.
2. `scripts/labels.sh setup <owner/repo>`. It creates the labels, or updates
   their colour and description; running it again changes nothing.
3. Remove any other review-routing labels only if the human confirms them by
   name.
4. `scripts/labels.sh sweep <owner/repo> <authors>`.
5. Show the human this paragraph for the repository's agent instructions
   (`AGENTS.md`, `CLAUDE.md` or similar), and add it only if they agree:

   > Pull requests are reviewed by agents through three labels:
   > `review:requested`, `review:approved`, `review:changes-requested`. Set
   > one and remove the other two in the same call. After every push to a
   > pull request, set `review:requested` again. Remove all three when it
   > merges or closes. The reviewing model is never the implementing model.
   > Only a human marks a pull request ready, and nothing merges without a
   > clean approval at the current head and a human's OK.

## implement

You write the change. You never review, approve or merge it.

**Start.**

1. Work in your own git worktree on a new branch from the up-to-date default
   branch. Never commit to the default branch, and never touch another
   agent's worktree.
2. Follow the repository's own instructions for commits, tests and pull
   request descriptions.

**Open the pull request early.**

1. As soon as the commits exist, push and open the pull request **as a
   draft**, then `scripts/labels.sh request <owner/repo> <pr>`.
2. Run the slower local checks after that, not before. If one fails, fold the
   fix in (below) and request review again.

**After every push,** run `scripts/labels.sh request <owner/repo> <pr>`.

**Fix review findings in place.**

1. Fold each fix into the commit it fixes: `git commit --fixup=<sha>`, then
   `GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash <base>`.
2. Push with `git push --force-with-lease`, to your own branch only.
3. Reply to each finding by its number or thread, naming the commit that
   fixes it. If you disagree, say why; do not resolve a thread you did not
   fix.

If the repository's instructions say to stack fix commits instead, follow
them.

**Watch** each pull request you labelled, every `every`, for up to `for`
after its last request:

| You see | Do |
|---|---|
| `review:changes-requested` | Read the review, fix, push, request review again. |
| `review:approved` with no failing or running CI on your head | Stop watching it. Report it as ready for the human. |
| `review:approved` with CI still running | Keep watching until checks finish; if any fail, fix, push and request review again. |
| Red CI on your head | Fix it, push, request review again. |
| Merge conflict with its base | Rebase onto the base, push, request review again. |
| A question from the human | Answer it, then go on watching. |

**Never:** approve, merge or close; add or remove human reviewers; mark a
draft ready; push to a branch someone else works on; review your own work.

## review

You judge other agents' pull requests. You never change them.

**Each tick,** list the open pull requests labelled `review:requested` in
scope: by default your own, otherwise those of `authors=`, plus any named by
`pr=` (only those, if `pr=` is given without `authors=`):

```sh
gh pr list --repo <owner/repo> --label review:requested --state open \
  --author @me --json number,title,headRefOid,author,isDraft
```

For a list of logins, run it once per `--author <login>`; for `all`, drop
`--author`.

For each one:

1. **Skip unchanged work.** Find your own latest review on it. If its body
   carries `<!-- review-flow head=<sha> -->` with the current head, skip the
   pull request: the label is stale, so set the verdict label you gave then.
2. **Check independence.** Read the `Assisted-by:` lines of the commits,
   the description and the comments; older work may carry `Co-Authored-By:`
   or `Assisted by` lines instead. If your model wrote any of it, do not
   review it.
   Leave the label and tell the human once. If no line names a model, review
   it.
3. **Review at the head.** Fetch `pull/<n>/head` and read the diff against its
   base, the description, the linked issue, earlier review threads and CI.
   Check that every earlier finding is fixed or answered. Always review the
   full diff regardless of CI state — never wait for CI to finish or skip the
   code review because a check failed.
4. **Write the review.**
   - Lead with the verdict in one sentence: approve if there are no P1 or P2
     findings and no failing check on the head; request changes otherwise.
   - Any failing (red) check on the head is enough to request changes, even on
     a clean diff — cite the failing check alongside any code findings.
   - Pending, skipped or absent checks, and unreadable branch-protection
     settings, are not findings and never delay or block an approval. Do not
     wait for green CI before finishing or posting the review.
   - Number the findings. Give each a `file:line`, the concrete failure (this
     input, this state, this wrong result) and a severity: P1 blocks the
     merge, P2 should be fixed, P3 is optional.
   - Put line-specific findings inline when the host allows it.
   - Keep it short. Report only what you checked; mark a doubt as a doubt.
   - End with the hidden marker `<!-- review-flow head=<full sha> -->` and
     the `Assisted-by:` line.
5. **Publish (or draft if asked).**
   - In `post` mode (the default for your own pull requests), **publish on
     GitHub in the same turn you finish the review.** Do not print the review
     and wait for `"y"`, `"post"` or confirmation — running `review` without
     `draft` is your authorization to publish.
   - On your own pull request, GitHub does not allow self-approval or
     self-request-changes, so post directly with
     `gh pr review <n> --comment` and state the verdict in the first line.
     Never treat that restriction as a reason to hold the review as a draft.
   - On someone else's pull request, `others=` decides (`draft` by default, or
     `post`). When posting on someone else's pull request, use
     `gh pr review <n> --approve` or `--request-changes` (falling back to
     `--comment` if GitHub refuses).
   - Only when `draft` was explicitly passed, or on someone else's pull
     request under `others=draft`, show the draft to the human and post only
     after their OK. While a draft waits, leave `review:requested` in place
     and set the verdict label only once the review is posted.
6. **Set the label** right after posting:
   `scripts/labels.sh verdict <owner/repo> <pr> approved` or
   `changes-requested`, matching your verdict. Do not delay setting
   `review:approved` for running, skipped, absent or unknown CI checks — only
   a failing check on the head turns the verdict to `changes-requested`.

If the head changes while you review, discard the review and start again on
the next tick.

**Never:** commit, push, rebase, merge or close; edit the pull request's
title, body or other labels; request human reviewers.

## orchestrate

You keep the flow moving for the human. You do not write the changes, and you
do not review them.

**Each tick,** work only on pull requests in scope (rule 7):

1. **Label hygiene.**
   - Run `scripts/labels.sh sweep <owner/repo> <authors>`.
   - Fix any open pull request whose label contradicts its state: two review
     labels, a verdict older than the head, or `review:requested` on a pull
     request whose head has a fresh review marker.
   - Check a pull request's state before labelling it.
2. **Routing.** Report pull requests in scope that wait on someone:
   - approved (with no failing or running CI) and ready for the human;
   - changes requested with no push since;
   - requested for longer than two reviewer ticks with no review;
   - red CI or merge conflicts.
3. **Merges.**
   - Propose them one at a time. Merge only after the human's explicit OK for
     that pull request at that moment, with the repository's merge method and
     a head check (`gh pr merge <n> --match-head-commit <sha>`).
   - Clear its review labels at once: `scripts/labels.sh clear`.
   - Leave the next merge until the previous one's release or deploy pipeline
     has reached its verification stage. On many pipelines a new push to the
     default branch cancels the previous commit's runs, so quick merges skip
     their checks.
4. **Releases.**
   - Judge a pipeline by its gate: the commit status or check it publishes,
     or the deployed version. Never judge it by a workflow run's conclusion,
     because a run whose jobs were all skipped also reports success.
   - Report a failed or cancelled stage at once.

**Never:** merge, close, promote or deploy without the human's OK for that
item; request human reviewers unless the human says so; delete branches,
worktrees or sessions that are not yours.

## When something goes wrong

Stop and report: what you saw, what you think caused it, what you propose.
Do not chain fixes the human did not ask for. Do not retry a refused action
in another way.
