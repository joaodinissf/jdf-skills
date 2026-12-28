---
name: second-opinion
description: Ask another coding agent (Codex, Claude, Grok, Antigravity, or any agent with a command-line tool) for an independent review, critique, diagnosis or piece of work, by calling its own CLI with the model, the reasoning effort and the access written out in the command. Covers writing a brief that does not hand over your own conclusion, holding the other agent to read-only and proving it, treating the answer as evidence to check, and resuming the same session for a follow-up. Use when asked to "ask Codex", "get a second opinion", "have Grok review this", "ask Claude", "run this past another model", "call agy", "ask it again", "resume the review", or to compare your own conclusion with an independent one.
---

# Second opinion

*Another model, told nothing of your reasoning, with the settings in plain sight.*

A second model finds what the first one cannot see: its own assumptions. That
only works under three conditions. You must know which model answered and how
hard it thought. It must not be able to change the work it is judging. And it
must reach its own conclusion, not confirm yours.

A wrapper or a plugin hides the first of these: it picks a model and an effort
from a config file, and the record does not say which. So call the vendor's own
command-line tool, and put every choice in the command.

The skill is the same from any harness. Codex can ask Claude with it, and
Claude can ask Codex. Ask a model other than the one you are: a second copy of
yourself shares your blind spots.

## Settle four things first

Say them to the user before the call, and again with the answer.

1. **Which tool and model.** The user names them, or you propose and they
   agree. Never fall back to a tool's default. `ask.sh <tool> models` lists
   what a tool offers. Model names go out of date quickly, so read the list;
   do not trust your memory. If the script lists nothing, read the tool's
   `--help` and the help of its subcommands (`debug`, `models`) yourself
   before you ask the user for a model id: a tool that seemed unable to list
   its models last month may do it today.
2. **How much effort.** The same rule: named, not defaulted.
3. **What access.** Read, write, or a copy to throw away. See *Access* below.
   A review is read.
4. **What leaves the machine.** The brief, and every file the other agent
   reads, goes to another company. If the user has not said that this provider
   may see this code, ask before the first call. Put no secret in a brief.

## Write the brief

The other agent knows only what the brief says. The brief also decides whether
the answer is independent.

- **Point at the thing, not at your view of it.** Give the paths, the commit,
  the document. Leave out your diagnosis, unless the task is to test it; then
  say "this is a claim to test", not "this is what we found".
- **Ask for the opposite of agreement.** "Do not trust this. Find what is
  wrong, weak or missing." An agent asked "is this right?" says yes.
- **Ask specific questions.** Each one must have an answer you could check.
  End with one that forces a choice: "what is the most important thing this
  gets wrong?"
- **Ask how it knows.** "Separate what you verified from what you inferred.
  Give the file and line. Say what you did not check."
- **Say what it must not do**, in the brief as well as in the access setting:
  no edits, no commits, no pushes, no posts, no secrets printed.
- **Fix the shape of the answer** when you will compare several: the same
  table, the same order.
- **Make it stand alone.** No "as discussed". It has not seen the conversation.

Keep the brief in a file beside the answer. It is half of the record.

## Run it

```sh
scripts/ask.sh codex --model <id> --effort <level> --dir <repo> --out <answer.md> < brief.md
```

The script runs one of four tools (`codex`, `claude`, `grok`, `agy`) and prints a
receipt: the tool and its version, the model, effort and access that were
asked for, the session id, and where the brief, the answer and the log are.
For Codex it also prints what the tool itself said it ran with. Give that
receipt to the user with the answer, and keep it: the id is how you ask again.

A real review takes minutes. Run it in the background and do other work; do
not wait in a loop.

To ask several models the same thing, give each the same brief and its own
`--out`. Do not show one the other's answer until both are in.

For a tool the script does not know, read its `--help` and find five things:
how to run one prompt without the interactive screen, how to name the model,
how to set the effort, how to limit what it may change, and where the answer
comes out. Then run the probe below by hand before you trust the limit.

## Access

| Access | Means | Use for |
|---|---|---|
| `read` | The tool is told to change nothing | Review, critique, diagnosis |
| `write` | The tool may change files under `--dir` | Work you asked it to do |
| a copy | `write`, on a standalone clone you will delete | When read cannot be enforced, or the tool must run commands |

"Read" is a setting in someone else's program, and it may not hold. Test it:

```sh
scripts/ask.sh codex probe --model <id> --effort <level>
```

The probe asks the tool to create a file in an empty folder and reports
whether the file appeared. It does this in a new session, then again after
resuming that session. Exit 0 means the access did what it said. Exit 3
means the tool gave no answer: the session died, and the missing file proves
nothing. Run it once for each tool and machine, and again after the tool is
updated or its config changes.

What the probe showed on one machine, in December 2026. Treat it as a list of
things to look for, not as a promise:

| Tool | Read | Write | Seen |
|---|---|---|---|
| `codex` 0.177 | `-c sandbox_mode=read-only -c approval_policy=never` | `-c sandbox_mode=workspace-write -c approval_policy=never` | With the read-only sandbox alone, a user config with an approval reviewer let the write through. The sandbox is only binding with approvals off. |
| `claude` 2.1 | `--permission-mode plan` | `--permission-mode acceptEdits` | Held on the first try, but plan mode may write a plan file under `~/.claude/plans`. Whether it lets it run a command was not tested. |
| `grok` 1.0 | `--permission-mode plan` | `--permission-mode auto` | `acceptEdits` and `dontAsk` wrote nothing in a run with nobody to ask. |
| `agy` 1.6 | `--mode plan --sandbox` | `--mode accept-edits --sandbox` | `--sandbox` alone does not stop writes in the folder. In plan mode the first shell command is refused and ends the session with no answer, even when the brief needs none: the model reaches for `ls` or `grep` by habit. `ask.sh` therefore starts each `agy` read brief with a rule against them. In write access (1.6.4) it still refuses every shell command when nobody can approve one, so the answer comes back empty. |

Two things were not tested: whether a tool in read access can reach the
network, and whether it can read outside `--dir`. If the brief needs an issue
or a web page, put the text in the brief.

Before a brief that needs commands (git, a test run), check that the access
you chose lets the tool run them. The probe reports this as "can run shell
commands". A file written with an edit tool does not prove it: in December
2026 `agy` wrote the probe file in write access yet refused every shell
command, because a run with nobody to ask cannot approve one, and the real
run came back empty. When the tool cannot run commands, either keep the brief
to reading files and run the commands yourself, or ask the user whether to
allow them (`agy` needs an allow-rule or `--dangerously-skip-permissions`).

When a tool cannot be held to read and still do the job, give it a copy: a
standalone clone at the commit under review (`git clone --no-local`, then
`git remote remove` for every remote), run with `write` there, read the
answer, delete the clone. Do not use a git worktree for this: it shares the
real repository's branches, remotes and hooks, so a commit, a deleted branch
or a push from it reaches the real repository. A tool allowed to run any
command still runs as the user, with the user's credentials, so a clone only
protects the checkout; the brief must still forbid pushes and posts.

## Read the answer

The answer is a witness statement, not a verdict.

- **Check each claim you intend to act on** against the code, yourself. A
  second model is wrong in the same confident voice as the first.
- **Sort it** into: confirmed, wrong, could not check. Tell the user all
  three, with the reason for each "wrong".
- **Keep the disagreement.** Where it contradicts you and you cannot settle
  it, say so and give both positions. Do not average them.
- **Say who said it.** "Codex (model, effort) says" stays attached to its
  claims. Do not turn them into your own findings.
- **An empty or odd answer is a failed run**, not a clean bill. The script
  exits non-zero when the answer is empty; read the log.

## Ask again

A second question on the same work goes to the same session. The other agent
has already read the code, so the brief needs only what changed:

```sh
scripts/ask.sh codex --resume <session id> --model <id> --effort <level> \
  --dir <the same folder> --out <answer-2.md> < follow-up.md
```

- **Resume** to check a revision, to press on a finding, or to confirm a fix.
- **Start fresh** for a new question, or for the last check on something that
  matters. A resumed agent knows its own earlier view and tends to defend it.

Rules for a resumed session:

- **Name the session by its id**, from the receipt. Never use a tool's
  `--continue`: it opens the most recent session, which may be another one.
- **Name the model, effort and access again.** The script requires them and
  passes them on.
- **Use the same `--dir`,** and keep that folder until you are done. If you
  deleted the copy, recreate it first: same path, same commit.
- **Say what is new.** "Here is the revised text. Check it against the code
  and against your earlier findings; do not trust it." Do not pass on another
  model's answer unless testing that answer is the task.
- **A new `--out` for each round,** so that the first answer is not lost.

In December 2026 all four tools did this: each remembered the first turn, kept
to read in a session that had started with write, and failed on an unknown id
instead of starting a new session.

## When a tool changes

These tools change every week, and the flags in `ask.sh` will go stale. The
tool's `--help` is the authority, not this file. When a call fails or the
probe stops holding, read the help, correct the one line in `run()` and the
row in the table, and run the probe again.
