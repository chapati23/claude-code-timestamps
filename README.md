# Timestamps for Claude Code

**See when you sent each prompt and when Claude replied.** A Claude Code plugin that puts the local time on your prompts and on Claude's replies in the terminal.

![A Claude Code session in a terminal. Below each prompt, a grey line reads "UserPromptSubmit says: Sent" and the time. Each reply starts with the time in grey square brackets. A reply that starts with a heading has the time on its own line.](docs/img/terminal.png)

_A Claude Code 2.1.334 session with this plugin, recorded in a terminal and rendered to PNG. That version dimmed the time before each reply. It is now plain text by default (see [Dim the reply time](#dim-the-reply-time))._

## Install

You need:

| Requirement | Check it with |
|---|---|
| Claude Code 2.1.152 or newer (tested on 2.1.358) | `claude --version` |
| `bash` (on Windows, Git Bash provides it) | `bash --version` |
| `jq` 1.6 or newer on your `PATH` | `jq --version` |

Then run these two commands at the prompt of a Claude Code session:

```text
/plugin marketplace add chapati23/claude-code-timestamps
/plugin install timestamps@claude-code-timestamps
```

Or run them from a shell. This is also the form for an agent that installs the plugin for you:

```sh
claude plugin marketplace add chapati23/claude-code-timestamps
claude plugin install timestamps@claude-code-timestamps
```

`timestamps` is the plugin, and `claude-code-timestamps` is the marketplace that this repository provides.

**Then start a new Claude Code session.** A session that was already running does not show the reply times. An agent cannot restart your session: it should ask you to.

## Check that it works

In the new session, send any prompt. You should see:

- below the prompt: `UserPromptSubmit says: Sent 14:03:22`
- at the start of the reply: `[14:03:25]`

From a shell, `claude plugin list` shows `timestamps@claude-code-timestamps` with `Status: ✔ enabled`.

## If the times do not show

The hooks never stop Claude Code. On any error they print nothing, and you see the original text. So a missing time has one of these causes:

| What you see | Likely cause | What to do |
|---|---|---|
| No `Sent` line | The plugin is not installed or not enabled, or Claude Code is older than 2.1.152 | Run `claude plugin list` and `claude --version`. |
| A `Sent` line, but no time on replies | `jq` is missing or older than 1.6 | Run `jq --version`, and install or update `jq`. |
| | The session started before the install | Start a new session. |
| | Another plugin or setting has a `MessageDisplay` hook (see [Limits](#limits)) | Turn the other hook off, or combine both in one hook. |
| `[2m` or `␛[2m` before the time | Plugin version 0.1.0 with Claude Code 2.1.353 or newer, which shows escape codes as characters | [Update the plugin](#update-and-remove), then start a new session. If you installed [without the plugin system](#without-the-plugin-system), repeat step 1 there instead. |

## What you get

- **Below each prompt**, a line with the time you sent it: `Sent 13:01:42`. Claude Code puts `UserPromptSubmit says:` in front of it. It is a separate line because Claude Code lets a hook change how a reply is shown, but not how your prompt is shown. To show you something, a prompt hook can only add a message below the prompt. Claude Code puts the hook's name in front of that message, so the plugin cannot remove the label.
- **At the start of each reply**, the time in brackets: `[13:01:45]`. Some Markdown must start its own line to render: a `#` heading, a list, a quote, a table that starts with `|`, a code block, a horizontal rule or a link reference definition. When a reply starts with one of these, the time goes on its own line.

Times are local and use the 24-hour clock, `HH:MM:SS`. Claude Code's own `done 1:01 PM` line is separate and keeps its format. The plugin has no settings.

**The trade-off:** with the plugin, Claude Code shows a reply line by line instead of word by word. A long one-line paragraph appears when it is complete.

Claude does not see the times. They change only what your terminal shows: the transcript and Claude's context keep the original text. So you cannot ask Claude when you sent a prompt.

### Dim the reply time

Start Claude Code with `CLAUDE_CODE_SHOW_HIDDEN_CHARACTERS=0` to have the reply time dimmed. Dimming needs terminal escape codes, and since 2.1.353 Claude Code shows those as characters unless this variable is off.

**The cost:** the variable applies to all of Claude Code. Invisible characters in any text then stay invisible, and they can hide content from you.

## Limits

- **Terminal only.** The hooks run only in the interactive terminal (`CLAUDE_CODE_ENTRYPOINT` is `cli`). In `claude -p` and Agent SDK runs they print nothing, because there the reply hook would change the output that scripts read.
- **A reply that only calls tools gets no time.**
- **Other hooks that change replies.** The reply time comes from a `MessageDisplay` hook, the hook that changes how a reply is displayed. Claude Code 2.1.334 shows the result of only one such hook for each reply. In a test with this plugin and a second one, only the time showed. To have both changes, combine them in one hook.
- **Unusual reply starts.** A reply whose first line is blank, or that starts with a horizontal rule with Windows line ends, gets the time inline. The first block of that reply can then render wrong.

<details>
<summary>A rare display glitch</summary>

This affects only the [dimmed time](#dim-the-reply-time). If the first paragraph of a reply holds `](`, as in `Title](x)`, Markdown can read the end of the dimming code as the start of a link. That paragraph then renders wrong.

</details>

## Update and remove

Claude Code updates an installed plugin only when its version changes. To take a new version, run this from a shell, then start a new session:

```sh
claude plugin marketplace update claude-code-timestamps
claude plugin update timestamps@claude-code-timestamps
```

To remove the plugin and its marketplace:

```sh
claude plugin uninstall timestamps@claude-code-timestamps --scope user
claude plugin marketplace remove claude-code-timestamps --scope user
```

The install commands above use the user scope. If you installed with `--scope project` or `--scope local`, pass that scope here instead. Without `--scope`, the second command removes the marketplace from every scope.

## Without the plugin system

1. Download the two scripts:

   ```sh
   base=https://raw.githubusercontent.com/chapati23/claude-code-timestamps/main/scripts
   dir=~/.claude/bin
   mkdir -p "$dir"
   curl -fsSLo "$dir/prompt-timestamp.sh.new" "$base/prompt-timestamp.sh" &&
     curl -fsSLo "$dir/message-timestamp.sh.new" "$base/message-timestamp.sh" &&
     mv "$dir/prompt-timestamp.sh.new" "$dir/prompt-timestamp.sh" &&
     mv "$dir/message-timestamp.sh.new" "$dir/message-timestamp.sh"
   ```

   The scripts replace the installed copies only when both downloads succeed.

2. Add the hooks to `~/.claude/settings.json`:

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

   If the file already has a `hooks` object, keep it. Add each entry to the existing `UserPromptSubmit` or `MessageDisplay` list, or add the list if it is missing. Do not replace a list that is already there.

3. Start a new Claude Code session.

To update, run step 1 again. To remove, delete the two entries and the two scripts. Do not also install the plugin: the two copies would do the same work twice.

## How it works

Two hooks, each a short bash script:

- `scripts/prompt-timestamp.sh` is a `UserPromptSubmit` hook. It returns `{"systemMessage": "Sent HH:MM:SS"}`. Claude Code shows a `systemMessage` to you and does not add it to Claude's context.
- `scripts/message-timestamp.sh` is a `MessageDisplay` hook. Claude Code calls it for each group of streamed lines of a reply. For the first group, it returns the text with the time in front. The optional dimming is the terminal code for faint text (SGR 2), which SGR 22 ends.

## Contributing

The checks and the release rule are in [AGENTS.md](AGENTS.md). `bash tests/run.sh` tests the scripts in a clone of this repository, not an installed copy.

## License

MIT. See [LICENSE](LICENSE).
