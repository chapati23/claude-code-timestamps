# Agent instructions

This repository is a Claude Code plugin. The repository root is the plugin folder, and the marketplace in `.claude-plugin/marketplace.json` installs it from `main`.

- The hooks are `scripts/prompt-timestamp.sh` (`UserPromptSubmit`) and `scripts/message-timestamp.sh` (`MessageDisplay`). `hooks/hooks.json` registers them.
- Checks: `bash tests/run.sh`, `shellcheck scripts/*.sh tests/run.sh` and `claude plugin validate .`. Run all three before you open a pull request.
- A change to what the terminal shows needs a live check in a real Claude Code session: `claude --plugin-dir .` from this folder. Say in the pull request what you saw.
- The README states the limits of the hooks. When a change adds, removes or alters one, update the README in the same pull request.

## Releases

A release is a merge to `main` that raises `version` in `.claude-plugin/plugin.json`. Claude Code updates an installed copy only when that string changes.

- Raise it in every pull request that changes a file under `scripts/`, `hooks/` or `.claude-plugin/`. Do not raise it for a change to other files only.
- Before 1.0.0: raise `minor` and set `patch` to 0 when the person sees new or changed behaviour. Raise `patch` for a repair of behaviour that the README already describes. If you cannot tell, raise `minor`.
- Never use a version again, and never lower one.
- State the result in the pull request's Validation section: `**Version:** 0.1.0 → 0.2.0`, or `**Version:** not raised, no shipped file changed`.
