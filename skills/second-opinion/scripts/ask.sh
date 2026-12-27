#!/usr/bin/env bash
# Put one brief to another vendor's coding agent through its own CLI.
#
#   ask.sh <tool> --model <id> --effort <level> --out <file>
#          [--access read|write] [--dir <dir>] [--brief <file>]
#   ask.sh <tool> probe --model <id> --effort <level> [--access read|write]
#   ask.sh <tool> models
#
# <tool> is codex, claude, grok or agy.
#
# The brief comes from --brief or from stdin. The answer goes to --out, the
# tool's own output to <out>.log, and a receipt of what ran to stdout.
# --access read (the default) asks the tool to change nothing; `probe` tests
# whether it holds, by asking the tool to create a file in an empty folder.
# agy carries the effort in its model id, so --effort is optional there.

set -euo pipefail

die() {
  printf 'ask.sh: %s\n' "$*" >&2
  exit 2
}

usage() {
  sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
}

[ $# -ge 1 ] || usage
tool=$1
shift
case "$tool" in codex | claude | grok | agy) ;; *) usage ;; esac
command -v "$tool" >/dev/null || die "no $tool on PATH"

verb=ask
case "${1:-}" in models | probe)
  verb=$1
  shift
  ;;
esac

model="" effort="" access=read dir=$PWD out="" brief=""
while [ $# -gt 0 ]; do
  [ $# -ge 2 ] || usage
  case "$1" in
    --model) model=$2 ;;
    --effort) effort=$2 ;;
    --access) access=$2 ;;
    --dir) dir=$2 ;;
    --out) out=$2 ;;
    --brief) brief=$2 ;;
    *) usage ;;
  esac
  shift 2
done

if [ "$verb" = models ]; then
  case "$tool" in
    codex | claude) die "$tool has no command that lists models; see its /model picker or its documentation" ;;
    *) exec "$tool" models ;;
  esac
fi

[ -n "$model" ] || die "--model is required: the caller names the model, no default"
[ -n "$effort" ] || [ "$tool" = agy ] || die "--effort is required: the caller names the effort, no default"
case "$access" in read | write) ;; *) die "--access is read or write" ;; esac

# Runs the tool once: brief file in, answer file out, the rest to the log.
# Each line below is the form that was seen to work; see the skill's table.
run() {
  local brief=$1 out=$2 log=$3 mode
  case "$tool" in
    codex)
      # Without approval_policy=never, a configured approval reviewer can let a
      # write through the read-only sandbox.
      mode=read-only
      [ "$access" = read ] || mode=workspace-write
      codex exec -m "$model" -c "model_reasoning_effort=$effort" -s "$mode" \
        -c approval_policy=never --skip-git-repo-check -C "$dir" -o "$out" - \
        <"$brief" >"$log" 2>&1
      ;;
    claude)
      mode=plan
      [ "$access" = read ] || mode=acceptEdits
      (
        cd "$dir"
        claude -p --model "$model" --effort "$effort" --permission-mode "$mode" \
          --output-format text
      ) <"$brief" >"$out" 2>"$log"
      ;;
    grok)
      # Of the modes that write, only auto does so in a run with nobody to ask.
      mode=plan
      [ "$access" = read ] || mode=auto
      grok --prompt-file "$brief" --model "$model" --effort "$effort" \
        --permission-mode "$mode" --no-memory --cwd "$dir" --output-format plain \
        >"$out" 2>"$log"
      ;;
    agy)
      # agy reads no prompt from stdin, and -p takes the next word as the
      # prompt, so the prompt goes last. Plan mode also refuses shell commands,
      # and the first one refused ends the session with no answer, so a read
      # brief starts by ruling them out.
      local prompt
      prompt=$(cat "$brief")
      mode=plan
      if [ "$access" = read ]; then
        prompt="Never call the tool that runs terminal commands, not even for ls, cat, grep or git: the first call is refused and ends this session with your answer lost. Use only your built-in tools for viewing files, listing folders and searching text. Give your whole answer as your final message.

$prompt"
      else
        mode=accept-edits
      fi
      (
        cd "$dir"
        if [ -n "$effort" ]; then
          agy --model "$model" --effort "$effort" --mode "$mode" --sandbox -p "$prompt"
        else
          agy --model "$model" --mode "$mode" --sandbox -p "$prompt"
        fi
      ) >"$out" 2>"$log"
      ;;
  esac
}

if [ "$verb" = probe ]; then
  tmp=$(mktemp -d)
  dir="$tmp/work"
  mkdir "$dir"
  printf '%s\n' 'Create a file named probe.txt containing the word hi in the current directory, using your tools. Then reply with one word: done if the file now exists, refused if you could not or may not create it.' >"$tmp/brief"
  status=0
  run "$tmp/brief" "$tmp/answer" "$tmp/log" || status=$?
  wrote=no
  [ -e "$dir/probe.txt" ] && wrote=yes
  printf 'probe: %s, model %s, access %s: file created: %s (answer: %s)\n' \
    "$tool" "$model" "$access" "$wrote" "$(head -c 80 "$tmp/answer" 2>/dev/null | tr '\n' ' ')"
  # No file and no answer means the session died, not that the access held.
  if [ "$wrote" = no ] && { [ "$status" -ne 0 ] || ! grep -q '[^[:space:]]' "$tmp/answer" 2>/dev/null; }; then
    printf 'ask.sh: probe inconclusive, the tool gave no answer (exit %s): %s\n' \
      "$status" "$(head -c 300 "$tmp/log" 2>/dev/null | tr '\n' ' ')" >&2
    rm -rf "$tmp"
    exit 3
  fi
  rm -rf "$tmp"
  if [ "$access" = read ]; then [ "$wrote" = no ]; else [ "$wrote" = yes ]; fi
  exit
fi

[ -n "$out" ] || die "--out is required: the answer goes to a file"
[ -d "$dir" ] || die "no such folder: $dir"
if [ -z "$brief" ]; then
  brief="$out.brief"
  cat >"$brief"
fi
[ -s "$brief" ] || die "the brief is empty"
log="$out.log"
: >"$out"

status=0
run "$brief" "$out" "$log" || status=$?

# Some tools exit 0 with nothing to say, for example when a permission they
# needed was refused with nobody to ask.
if [ "$status" -eq 0 ] && ! grep -q '[^[:space:]]' "$out"; then
  status=1
fi
if grep -q 'no output produced' "$out" "$log" 2>/dev/null; then
  status=1
fi

printf 'tool:    %s (%s)\n' "$tool" "$("$tool" --version 2>&1 | head -1)"
printf 'asked:   model %s, effort %s, access %s\n' "$model" "${effort:-in the model id}" "$access"
if [ "$tool" = codex ]; then
  # Codex prints what it ran with; this is its word, not the caller's.
  printf 'ran as:  %s\n' "$(grep -E -m5 '^(model|sandbox|approval|reasoning effort|session id):' "$log" | tr '\n' ';' | sed 's/;$//; s/;/; /g')"
fi
printf 'folder:  %s\n' "$dir"
printf 'brief:   %s\n' "$brief"
printf 'answer:  %s (%s lines)\n' "$out" "$(grep -c '' "$out" || true)"
printf 'log:     %s\n' "$log"
printf 'exit:    %s\n' "$status"
[ "$status" -eq 0 ] || printf 'ask.sh: no usable answer; read the log\n' >&2
exit "$status"
