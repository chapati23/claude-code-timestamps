# Agent instructions

This repository is a Claude Code plugin. The repository root is the plugin folder, and the marketplace in `.claude-plugin/marketplace.json` installs it from `main`.

- The hooks are `scripts/prompt-timestamp.sh` (`UserPromptSubmit`) and `scripts/message-timestamp.sh` (`MessageDisplay`). `hooks/hooks.json` registers them.
- Checks: `bash tests/run.sh`, `shellcheck scripts/*.sh tests/run.sh` and `claude plugin validate .`. Run all three before you open a pull request.
- A change to what the terminal shows needs a live check in a real Claude Code session: `claude --plugin-dir .` from this folder. It ran this checkout, not the installed plugin, in a test on 2026-12-25. Say in the pull request what you saw.

  An agent can run the check in tmux. The tmux socket needs a run outside the command sandbox, through the normal approval. Keep `FORCE_COLOR=3`: a run from an agent's shell without it printed no styles.

  ```sh
  S=ts$$
  tmux -L "$S" new-session -d -s "$S" -x 110 -y 45 "env -u CLAUDECODE -u CLAUDE_CODE_ENTRYPOINT FORCE_COLOR=3 \
    claude --model haiku --setting-sources project --plugin-dir . 'Reply with exactly: Owls fly.'"
  sleep 25
  tmux -L "$S" capture-pane -e -p -t "$S" | grep -E 'Sent|Owls fly' | cat -v
  tmux -L "$S" kill-session -t "$S"
  ```

  For the dimmed time, add `CLAUDE_CODE_SHOW_HIDDEN_CHARACTERS=0` after `FORCE_COLOR=3`. Before the `[` of the time, dimmed shows a grey code (`^[[38;5;248m`) and plain shows only the reset `^[[39m`.
- The README states the limits of the hooks. When a change adds, removes or alters one, update the README in the same pull request.
- The repository's social preview is `docs/img/social-preview.png` (1280×640), built from `docs/img/source/social-preview.html`. After you edit the HTML, rebuild the PNG with Chrome from the repository root, then upload it under Settings → Social preview. GitHub does not read it from the repository.

  ```sh
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new --disable-gpu \
    --hide-scrollbars --force-device-scale-factor=1 --window-size=1280,640 \
    --virtual-time-budget=6000 --screenshot=docs/img/social-preview.png \
    "file://$PWD/docs/img/source/social-preview.html"
  ```

## Releases

A release is a merge to `main` that raises `version` in `.claude-plugin/plugin.json`. Claude Code updates an installed copy only when that string changes.

- Raise it in every pull request that changes a file under `scripts/`, `hooks/` or `.claude-plugin/`. Do not raise it for a change to other files only.
- Before 1.0.0: raise `minor` and set `patch` to 0 when the person sees new or changed behaviour. Raise `patch` for a repair of behaviour that the README already describes. If you cannot tell, raise `minor`.
- Never use a version again, and never lower one.
- State the result in the pull request's Validation section: `**Version:** 0.1.0 → 0.2.0`, or `**Version:** not raised, no shipped file changed`.
