# /key — switch Claude OAuth account by name

## Intent
Switch the active `CLAUDE_CODE_OAUTH_TOKEN` between several accounts quickly — when
one account's limit runs low, when its owner asks to save usage, or to pick a model —
instead of hand-editing `#` marks in `/persist/secrets/claude_api`.

## Goals / non-goals
- Goal: `/key <name>` inside Claude (and `key <name>` in zsh) activates that account.
- Goal: `/key` alone lists accounts and marks the active one.
- Goal: no token value is ever printed to the terminal or the chat.
- Non-goal: switching the token of an already-running `claude` (needs a restart:
  `/exit`, then `claude -c`). A live `apiKeyHelper` switch may be spiked later.
- Non-goal: status-line account name (left out for now).

## Approaches considered
- **A (picked):** keys live as files in a folder; a script comments every file and
  uncomments the chosen one; `claude` re-reads the folder at each launch.
- B: live switch via `apiKeyHelper` — unverified with subscription OAuth tokens, and
  touches `settings.json`, which Claude rewrites. Deferred.
- C: shell-only `key` command — included alongside A, since it's the same script.

The user's original idea ended with `exec zsh`; that would only replace Claude's own
subshell, so the `claude` wrapper re-reading the folder replaces it.

## Design
- `/persist/secrets/claude_api/` is a directory, one file per account (file name =
  account name), each holding one `export CLAUDE_CODE_OAUTH_TOKEN="…"` line, commented
  (`# export …`) in every file except the active one.
- `dotfiles/claude/helpers/claude-key.sh` (already linked via `claude/helpers`):
  - `claude-key.sh <name>`: unknown name → error + list, exit 1; otherwise comment the
    line in every file, uncomment it in `<name>`, print `switched to <name>`.
  - `claude-key.sh` (no arg): list names, mark the active one.
  - Tolerates a missing/empty folder with a clear message.
- `/key` command: `dotfiles/claude/commands/key.md` in this repo (so the nixos config sets
  it up), linked by `home/dev/ai-agents.nix` into `~/.config/claude/commands/` (itself a
  symlink to the claude-skills clone) once that dir exists. It runs the script with
  `"$ARGUMENTS"` and relays its output plus the restart hint.
- Editor backups (`name~`) in the folder are ignored by both the script and zsh.
- `home/shell/zsh.nix`: source every file in the folder instead of the single file;
  a `claude` function that re-sources the folder before running the real `claude`;
  a `key` alias to the script.
- `home/default.nix`: the missing-secrets fallback creates the folder (with one
  commented placeholder file) instead of a single file.
- Migration: the user runs a one-off command that splits the old file into the folder
  (Claude can't write to `/persist/secrets` and shouldn't handle token values).

## Constraints
- Repo rule: one short "why" comment per feature.
- Verify by building both hosts (`.#laptop`, `.#nix`).
- `home/dev/claude-lend.nix` uses its own token file and is unaffected.
