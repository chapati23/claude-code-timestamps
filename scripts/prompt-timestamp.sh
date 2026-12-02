#!/usr/bin/env bash
# UserPromptSubmit hook. Shows the local time each prompt was sent, as a "Sent HH:MM:SS" line below
# the prompt. It returns the line as systemMessage, which Claude Code shows to the user only; it
# adds nothing to Claude's context. It never blocks a prompt and exits 0 on every path.
# Like message-timestamp.sh, it runs only in the interactive terminal (CLAUDE_CODE_ENTRYPOINT is
# "cli"), so `claude -p` and Agent SDK runs get no line. With `--include-hook-events`, their
# streams still list this hook's start and finish, as for every registered hook.
set -u
[ "${CLAUDE_CODE_ENTRYPOINT:-}" = "cli" ] || exit 0
now="$(date "+%H:%M:%S")" || exit 0
printf "{\"systemMessage\":\"Sent %s\"}\n" "$now"
exit 0
