#!/usr/bin/env bash
# Feeds sample hook input to both scripts and checks what they print.
# Run from any directory: bash tests/run.sh. Needs bash and jq. Exits 1 when a case fails.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
msg="$root/scripts/message-timestamp.sh"
prompt="$root/scripts/prompt-timestamp.sh"
esc=$'\033'
time_re='[0-9]{2}:[0-9]{2}:[0-9]{2}'
fails=0
runs=0

# check NAME OUTPUT REGEX: the whole OUTPUT, newlines included, must match the extended regular
# expression REGEX (anchor it with ^ and $).
check() {
  runs=$((runs + 1))
  if [[ "$2" =~ $3 ]]; then
    printf "ok   %s\n" "$1"
  else
    printf "FAIL %s\n     got: %q\n" "$1" "$2"
    fails=$((fails + 1))
  fi
}

# check_empty NAME OUTPUT: OUTPUT must be empty.
check_empty() {
  runs=$((runs + 1))
  if [ -z "$2" ]; then
    printf "ok   %s\n" "$1"
  else
    printf "FAIL %s\n     got: %q\n" "$1" "$2"
    fails=$((fails + 1))
  fi
}

# raw ENTRYPOINT INDEX DELTA [HIDDEN]: what message-timestamp.sh prints. No output leaves the batch
# as it was; an empty displayContent would hide it.
raw() {
  jq -cn --argjson i "$2" --arg d "$3" '{index: $i, delta: $d}' |
    CLAUDE_CODE_ENTRYPOINT="$1" CLAUDE_CODE_SHOW_HIDDEN_CHARACTERS="${4:-}" bash "$msg"
}

# display ENTRYPOINT INDEX DELTA [HIDDEN]: the displayContent that message-timestamp.sh returns, or
# "wrong event" when the response does not name MessageDisplay.
display() {
  raw "$@" | jq -r '.hookSpecificOutput | if .hookEventName == "MessageDisplay" then .displayContent else "wrong event" end'
}

plain="\\[${time_re}\\]"
dim="${esc}\\[2m${plain}${esc}\\[22m"

# Prompt hook.
check "prompt: Sent line in the terminal" \
  "$(CLAUDE_CODE_ENTRYPOINT=cli bash "$prompt" </dev/null | jq -r .systemMessage)" "^Sent ${time_re}$"
check_empty "prompt: nothing for claude -p" "$(CLAUDE_CODE_ENTRYPOINT=sdk-cli bash "$prompt" </dev/null)"
check_empty "prompt: nothing without an entrypoint" "$(env -u CLAUDE_CODE_ENTRYPOINT bash "$prompt" </dev/null)"

# Message hook: where the time goes.
check "message: plain time inline before text" "$(display cli 0 "Owls fly.")" "^${plain} Owls fly\\.$"
check_empty "message: later batches unchanged" "$(raw cli 1 "more text")"
check_empty "message: nothing for claude -p" "$(raw sdk-cli 0 "Owls fly.")"
for start in "## Bats" "- item" "1. item" '```sh' "> quote" "| a | b |" "---" "- - -" "_ _ _" "*  *  *" "---- ----" "    code" $'\tcode' $'  \tcode' "[x]: https://example.com"; do
  check "message: own line before \"$start\"" "$(display cli 0 "$start")" "^${plain}"$'\n\n'"$(printf "%s" "$start" | sed 's/[][\.*^$|+?(){}]/\\&/g')$"
done
check "message: inline before a word that starts with #" "$(display cli 0 "#hashtag")" "^${plain} #hashtag$"

# Message hook: CLAUDE_CODE_SHOW_HIDDEN_CHARACTERS.
for value in 1 true yes on nope "o ff"; do
  check "message: plain time when hidden characters is \"$value\"" \
    "$(display cli 0 "Owls fly." "$value")" "^${plain} Owls fly\\.$"
done
check "message: plain time when hidden characters is unset" \
  "$(printf '{"index":0,"delta":"Owls fly."}' | env -u CLAUDE_CODE_SHOW_HIDDEN_CHARACTERS CLAUDE_CODE_ENTRYPOINT=cli bash "$msg" | jq -r .hookSpecificOutput.displayContent)" \
  "^${plain} Owls fly\\.$"
for value in 0 false " FALSE " no Off; do
  check "message: dimmed time when hidden characters is \"$value\"" \
    "$(display cli 0 "Owls fly." "$value")" "^${dim} Owls fly\\.$"
done

# Both hooks exit 0. Exit status 2 from UserPromptSubmit would block the prompt.
runs=$((runs + 1))
if CLAUDE_CODE_ENTRYPOINT=cli bash "$prompt" </dev/null >/dev/null &&
  printf '{"index":0,"delta":"x"}' | CLAUDE_CODE_ENTRYPOINT=cli bash "$msg" >/dev/null; then
  printf "ok   both: exit 0\n"
else
  printf "FAIL both: non-zero exit\n"
  fails=$((fails + 1))
fi

# Both hooks show local time. Asia/Kathmandu is UTC+05:45, so a UTC time cannot pass.
# within_clock NAME COMMAND...: the HH:MM in the output of COMMAND is the local time before or after.
within_clock() {
  local name="$1" before out after
  shift
  before="$(TZ=Asia/Kathmandu date +%H:%M)"
  out="$(TZ=Asia/Kathmandu "$@")"
  after="$(TZ=Asia/Kathmandu date +%H:%M)"
  check "$name" "$out" "(^|[^0-9])(${before}|${after}):[0-9]{2}"
}
within_clock "prompt: local time" env CLAUDE_CODE_ENTRYPOINT=cli bash "$prompt"
within_clock "message: local time" display cli 0 "Owls fly."

# Both hooks exit 0 on bad input.
runs=$((runs + 1))
if printf "not json" | CLAUDE_CODE_ENTRYPOINT=cli bash "$msg" >/dev/null 2>&1; then
  printf "ok   message: exit 0 on invalid input\n"
else
  printf "FAIL message: non-zero exit on invalid input\n"
  fails=$((fails + 1))
fi

printf "%d cases, %d failed\n" "$runs" "$fails"
[ "$fails" -eq 0 ]
