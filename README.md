# claude-code-timestamps

**See when you sent each prompt and when Claude replied.** A Claude Code plugin that puts the local time on your prompts and on Claude's replies in the terminal.

Type these two commands at the prompt of a Claude Code session, then start a new session:

```
/plugin marketplace add chapati23/claude-code-timestamps
/plugin install timestamps@claude-code-timestamps
```

You need Claude Code 2.1.152 or newer, `bash`, and `jq` 1.6 or newer on your `PATH`. On Windows, `bash` comes with Git Bash.

![A Claude Code session in a terminal. Below each prompt, a grey line reads "UserPromptSubmit says: Sent" and the time. Each reply starts with the time in grey square brackets. A reply that starts with a heading has the time on its own line.](docs/img/terminal.png)

_Recorded in Claude Code 2.1.334 with this plugin, then drawn as an image. In a real terminal, the time before each reply is dimmed; the image shows it in grey._

## What you get

- **Below each prompt**, a line with the time you sent it: `Sent 13:01:42`. Claude Code puts `UserPromptSubmit says:` in front of it. The plugin cannot change that label.
- **At the start of each reply**, the time in dimmed brackets: `[13:01:45]`. When a reply starts with a `#` heading, a list, a quote, a table that starts with `|`, a code block or a horizontal rule, the time goes on its own line, so that the Markdown still renders.

Times are local and use the 24-hour clock, `HH:MM:SS`.

Claude does not see the times. They change only what your terminal shows: the transcript and Claude's context keep the original text.

## Limits

- **Terminal only.** The hooks run when `CLAUDE_CODE_ENTRYPOINT` is `cli`, which is the interactive terminal. In `claude -p` and Agent SDK runs, they print nothing. There, the reply hook would change the output text that scripts read.
- **Replies appear line by line.** With any `MessageDisplay` hook, Claude Code renders a reply line by line, after the hook returns, instead of word by word. A long one-line paragraph appears when it is complete.
- **A reply that only calls tools gets no time.**
- **Start a new session after you install.** In Claude Code 2.1.333, a session that was already running when the hooks were added showed the `Sent` line but no reply times.
- **Visible escape codes.** If you set `CLAUDE_CODE_SHOW_HIDDEN_CHARACTERS` to `1`, `true`, `yes` or `on`, the reply time is not dimmed, because Claude Code would print the dimming codes as characters. When the variable is not set, a Claude Code feature flag decides whether those codes show, and the hook cannot read that flag.
- **Other hooks that change replies.** Claude Code 2.1.334 shows the result of only one `MessageDisplay` hook for each reply. In a test with this plugin and a second hook that also changed replies, only the time showed. To have both changes, combine them in one hook.
- **Unusual reply starts.** The time goes on its own line only for the Markdown starts listed above. A reply whose first line is blank, or a horizontal rule with Windows line ends, gets the time inline, which can change how that first block renders.
- **A stray `](` in the first paragraph of a reply**, as in `Title](x)`, can join the end of the dimming code into a Markdown link.

## Update and remove

Claude Code updates an installed plugin only when its version changes. To take a new version, run this from a shell, then restart Claude Code:

```
claude plugin marketplace update claude-code-timestamps
claude plugin update timestamps@claude-code-timestamps
```

To remove it: `claude plugin uninstall timestamps@claude-code-timestamps`.

## Without the plugin system

Copy `scripts/prompt-timestamp.sh` and `scripts/message-timestamp.sh` to a folder, for example `~/.claude/bin/`. Then add the hooks to `~/.claude/settings.json`:

```json
{
  "hooks": {
    "UserPromptSubmit": [
      { "hooks": [{ "type": "command", "command": "bash ~/.claude/bin/prompt-timestamp.sh", "timeout": 5 }] }
    ],
    "MessageDisplay": [
      { "hooks": [{ "type": "command", "command": "bash ~/.claude/bin/message-timestamp.sh", "timeout": 5 }] }
    ]
  }
}
```

If your settings already have a `hooks` object, add the two entries to it. Do not also install the plugin: the two copies would do the same work twice.

## How it works

Two hooks, each a short bash script:

- `scripts/prompt-timestamp.sh` is a `UserPromptSubmit` hook. It returns `{"systemMessage": "Sent HH:MM:SS"}`. Claude Code shows a `systemMessage` to you and does not add it to Claude's context.
- `scripts/message-timestamp.sh` is a `MessageDisplay` hook. Claude Code calls it for each batch of streamed lines of a reply. For the first batch, it returns the text with the time in front, as `displayContent`. The dimming is the terminal code SGR 2, ended by SGR 22.

On any error, both scripts print nothing and exit 0, and Claude Code shows the original text.

To check the scripts, run `bash tests/run.sh`. It feeds sample hook input to both and needs `jq`.

## License

MIT. See [LICENSE](LICENSE).
