#!/usr/bin/env bash
# MessageDisplay hook. Puts the local time, as "[HH:MM:SS] ", in front of each assistant message on
# screen. The time is dimmed (SGR 2, ended by SGR 22) so that it stands apart from the message text;
# Claude Code passes these escape codes through to the terminal. Known limit: the "[" of the closing
# code can open a Markdown link when the first paragraph holds a stray "](", as in "Title](x)";
# a backslash before it makes Claude Code drop the ESC byte instead.
#
# Claude Code calls this hook once per batch of streamed lines; only the first batch of a message
# (index 0) gets the time, so each message shows it once. A heading, list, quote, table, horizontal
# rule, code block or link reference definition must start its line to render, so when the message
# starts with one of those markers, the time goes on its own line, followed by a blank line,
# instead. A table without a leading "|" is not detected and gets the inline time in its first cell.
#
# In an interactive terminal session the change is display-only: the transcript and what Claude
# sees keep the original text. In `claude -p` and Agent SDK runs, the replacement becomes the output
# text, which would break scripts that parse it. The hook therefore runs only when
# CLAUDE_CODE_ENTRYPOINT is "cli", the interactive terminal; `claude -p` sets "sdk-cli".
#
# Cost: with any MessageDisplay hook, Claude Code renders a message line by line, after the hook
# returns, instead of token by token. A long single-line paragraph appears when it is complete.
#
# Fail safe: on any error the hook prints nothing and exits 0, and Claude Code shows the original
# text. Claude Code waits for this hook before it renders each batch, so it must stay fast.
set -u
[ "${CLAUDE_CODE_ENTRYPOINT:-}" = "cli" ] || exit 0
command -v jq >/dev/null 2>&1 || exit 0
# CLAUDE_CODE_SHOW_HIDDEN_CHARACTERS makes Claude Code print each ESC byte as a visible character,
# so the time is not dimmed when it is on. Claude Code 2.1.333 trims the value, ignores case and
# treats 1, true, yes and on as on. When the variable is unset or unrecognized, a Claude Code
# feature flag decides; the hook cannot read that flag and dims the time.
# jq reads the clock and the variable itself, after the index check, so a later batch starts no
# other process. $ENV and strflocaltime need jq 1.6 or newer.
jq -c '
  select(.index == 0)
  | (now | strflocaltime("%H:%M:%S")) as $ts
  | (($ENV.CLAUDE_CODE_SHOW_HIDDEN_CHARACTERS // "") | gsub("\\s"; "") | ascii_downcase) as $hidden
  | (if (.delta | test("^( {0,3}\t| {4}| {0,3}(#{1,6}(\\s|$)|[-*+]\\s|[0-9]+[.)]\\s|```|~~~|>|\\||\\[[^\\]]+\\]:|((-[ \t]*){3,}|(\\*[ \t]*){3,}|(_[ \t]*){3,})(\n|$)))")) then "\n\n" else " " end) as $sep
  | (if (["1", "true", "yes", "on"] | index($hidden)) then "[" + $ts + "]" else "\u001b[2m[" + $ts + "]\u001b[22m" end) as $stamp
  | {hookSpecificOutput: {hookEventName: "MessageDisplay", displayContent: ($stamp + $sep + .delta)}}
' 2>/dev/null
exit 0
