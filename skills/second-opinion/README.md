# second-opinion

*Another model, told nothing of your reasoning, with the settings in plain sight.*

Asks another coding agent for an independent review, critique, diagnosis or
piece of work, by calling its own command-line tool. It knows Codex, Claude,
Grok and Antigravity, and says how to add any other. It works from any
harness: Codex can ask Claude with it, and Claude can ask Codex.

It exists because of three ways a second opinion goes wrong:

- **You do not know who answered.** A wrapper picks the model and the effort
  from a config file. Here both are required on every call, and a receipt says
  what ran.
- **The reviewer can change what it reviews.** "Read-only" is a setting in
  someone else's program. A probe asks the tool to create a file and reports
  whether it could.
- **The reviewer agrees with you.** The skill says how to write a brief that
  points at the code and not at your conclusion, and how to read the answer as
  evidence to check.

```sh
scripts/ask.sh codex --model <id> --effort <level> --dir <repo> --out answer.md < brief.md
scripts/ask.sh codex --resume <session id> --model <id> --effort <level> --dir <repo> --out answer-2.md < follow-up.md
scripts/ask.sh codex probe --model <id> --effort <level>
scripts/ask.sh grok models
```

It needs the tools you want to call, installed and signed in. It installs
nothing.

## Install

```sh
npx skills add joaodinissf/jdf-skills -s second-opinion
```
