# /key Account Switch Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `/key <name>` (in Claude) and `key <name>` (in zsh) make one account's OAuth token the active one; `claude` picks it up on its next launch.

**Architecture:** Keys live one-per-file in `/persist/secrets/claude_api/`. A bash script comments the token line in every file and uncomments it in the chosen one. zsh sources the folder at startup, and a `claude` function re-sources it before every launch, so already-open terminals follow the switch.

**Tech Stack:** bash, GNU sed, zsh (home-manager `programs.zsh`), Claude Code user command (markdown with `!` bash).

**Spec:** `docs/superpowers/specs/2026-12-02-claude-key-switch-design.md`

## Global Constraints

- Never print a token value: not in script output, test output, or chat.
- Key dir default `/persist/secrets/claude_api`, overridable by env `CLAUDE_KEY_DIR` (tests use it).
- Token line format: `export CLAUDE_CODE_OAUTH_TOKEN="…"`, commented form `# export CLAUDE_CODE_OAUTH_TOKEN="…"`.
- Repo rule: at most one short "why" comment per feature; no paragraphs.
- Git: the user runs all git writes; "commit" steps mean *print* the commands. No Claude attribution trailer.
- Verify Nix changes with `nixos-rebuild build --flake .#laptop` and `.#nix`.

## Review Focus

- Name typed in a different case (`/key OSC` vs file `osc`) → should switch, matching case-insensitively when exactly one file matches.
- Name containing `/` or starting with `.` (`/key ../ssh/x`) → rejected, nothing touched.
- Target file with no token line → error, other files left unchanged (validate before editing).
- All files commented (no active key) → `claude` wrapper must not keep a stale token from the old shell env (unset before sourcing).
- `/key` run from inside Claude may be sandboxed (writes to `/persist/secrets` denied) → Task 3 verifies and adds a sandbox exclusion if needed.

---

### Task 1: `claude-key.sh` switcher script

**Files:**
- Create: `dotfiles/claude/helpers/claude-key.sh` (executable; already linked to `~/.config/claude/helpers/` via `home/dotfiles.nix`)
- Test: `/tmp/claude-1000/-persist-nixos-config/810cdc75-ad73-4816-bd17-bec71509ed4a/scratchpad/claude-key.test.sh` (throwaway, not committed)

**Interfaces:**
- Produces: `claude-key.sh [name]`
  - no arg: prints each key name on its own line, sorted, active one prefixed `* `, others `  `; exit 0.
  - `name` found: edits files, prints `switched to <name>`; exit 0.
  - unknown name: stderr `no key named <name>`, then the list; exit 1.
  - invalid name (`/` or leading `.`): stderr `invalid key name`; exit 1.
  - target has no token line: stderr `<name> has no CLAUDE_CODE_OAUTH_TOKEN line`; exit 1; no file modified.
  - dir missing or empty: stderr `no keys in <dir>`; exit 1.
  - "active" = file containing a line matching `^export CLAUDE_CODE_OAUTH_TOKEN=`.

- [ ] **Step 1: Write the failing test** (bash, builds a temp dir with fake tokens `fake-a`, `fake-b`, `fake-c` in files `aayush`, `osc`, `nitin`; `aayush` active)

Assertions (each prints PASS/FAIL, script exits non-zero on any FAIL):
```bash
out=$(CLAUDE_KEY_DIR=$d "$S")                 ; [[ $out == *"* aayush"* && $out == *"  osc"* ]]
out=$(CLAUDE_KEY_DIR=$d "$S" osc)             ; [[ $out == "switched to osc" ]]
grep -q '^export CLAUDE_CODE_OAUTH_TOKEN="fake-b"' $d/osc
grep -q '^# export CLAUDE_CODE_OAUTH_TOKEN="fake-a"' $d/aayush
[[ $(stat -c %a $d/osc) == 600 ]]             # permissions preserved
CLAUDE_KEY_DIR=$d "$S" OSC >/dev/null         # case-insensitive
! CLAUDE_KEY_DIR=$d "$S" nobody 2>/dev/null   # exit 1
! CLAUDE_KEY_DIR=$d "$S" ../x 2>/dev/null
echo junk > $d/broken; ! CLAUDE_KEY_DIR=$d "$S" broken 2>/dev/null
grep -q '^export' $d/osc                      # osc still active after failed switch
! CLAUDE_KEY_DIR=$d "$S" osc 2>&1 | grep -q fake-   # no token ever printed (also run for list)
! CLAUDE_KEY_DIR=$tmp/empty "$S" 2>/dev/null
```

- [ ] **Step 2: Run it, verify it fails** — `bash …/claude-key.test.sh` → FAIL (script missing).

- [ ] **Step 3: Implement `dotfiles/claude/helpers/claude-key.sh`** — `#!/usr/bin/env bash`, `set -euo pipefail`, `command sed`/`command grep` style not needed (non-interactive bash, no aliases). Resolve name: exact file match first, else unique case-insensitive match. Validate target before editing anything. Toggle only the token line:
  comment: `sed -i 's/^export CLAUDE_CODE_OAUTH_TOKEN=/# export CLAUDE_CODE_OAUTH_TOKEN=/'` on every file;
  uncomment: `sed -i 's/^#[[:space:]]*export CLAUDE_CODE_OAUTH_TOKEN=/export CLAUDE_CODE_OAUTH_TOKEN=/'` on the target. One header comment line only.

- [ ] **Step 4: Run test, verify all PASS.** Also `shellcheck dotfiles/claude/helpers/claude-key.sh` (via `nix run nixpkgs#shellcheck --` if not installed) → no warnings.

- [ ] **Step 5: Print commit command for the user**
```bash
git -C /persist/nixos-config add dotfiles/claude/helpers/claude-key.sh docs/superpowers/specs/2026-12-02-claude-key-switch-design.md docs/superpowers/plans/2026-12-02-claude-key-switch.md
git -C /persist/nixos-config commit -m "claude-key: switch active OAuth token by account name"
```

### Task 2: zsh loading, `claude` wrapper, `key` alias, fallback folder

**Files:**
- Modify: `home/shell/zsh.nix:95-98` (secrets block) and `home.shellAliases`
- Modify: `home/default.nix:55,58` (missing-secrets fallback)

**Interfaces:**
- Consumes: `~/.config/claude/helpers/claude-key.sh` (Task 1).
- Produces: zsh function `_claude_key_load` (unsets `CLAUDE_CODE_OAUTH_TOKEN`, then sources every file in `/persist/secrets/claude_api/*(N)`); function `claude() { _claude_key_load; command claude "$@" }`; alias `key = "~/.config/claude/helpers/claude-key.sh"`.

- [ ] **Step 1: zsh.nix** — replace the `claude_api` source line with `_claude_key_load` definition + one call, and the `claude` function; add `key` alias. One comment: why the wrapper exists (re-read key on every launch so `/key` applies without `exec zsh`).
- [ ] **Step 2: default.nix** — replace `touch …/claude_api` + its echo with `mkdir -p /persist/secrets/claude_api` and a placeholder `/persist/secrets/claude_api/example` containing `# export CLAUDE_CODE_OAUTH_TOKEN=your_token_here`.
- [ ] **Step 3: Build both hosts** — `nixos-rebuild build --flake .#laptop` and `nixos-rebuild build --flake .#nix` → both succeed.
- [ ] **Step 4: Check generated zshrc** — `grep -n '_claude_key_load\|command claude' result/…` (or the built home-files `.zshrc`) shows the function and wrapper.
- [ ] **Step 5: Print commit command for the user**
```bash
git -C /persist/nixos-config add home/shell/zsh.nix home/default.nix
git -C /persist/nixos-config commit -m "zsh: load Claude key from per-account folder; claude wrapper re-reads it"
```

### Task 3: `/key` command, migration, live check

**Files:**
- Create: `~/Viscous/claude-skills/plugins/viscous-skills/commands/key.md` (sandbox blocks Claude writing there: write it to the scratchpad and print a `cp` for the user, unless the Write tool is permitted)

**Interfaces:**
- Consumes: `claude-key.sh` (Task 1).

- [ ] **Step 1: Write `key.md`**
```markdown
---
description: Switch Claude OAuth account (/key <name>; /key lists)
argument-hint: [name]
allowed-tools: Bash(~/.config/claude/helpers/claude-key.sh:*)
---
!`~/.config/claude/helpers/claude-key.sh $ARGUMENTS`

Repeat the output above exactly. If it starts with "switched to", add one line:
"Run /exit, then `claude -c` to continue on this account." Do nothing else.
```
- [ ] **Step 2: Print the migration for the user to run** (splits the old file by its `# name` suffix into lowercase-hyphenated file names, chmod 600, keeps the original as `/persist/secrets/claude_api.bak`). Claude must not run it or read the result's contents; verify only with `ls -l /persist/secrets/claude_api/` and `claude-key.sh` (list).
- [ ] **Step 3: User runs `rebuild`** right after migration (between the two, new shells have no token).
- [ ] **Step 4: Live check** — in a fresh `claude`, `/key` lists six names with the active one starred; `/key osc` prints `switched to osc`. If it fails with read-only/permission errors, the sandbox is blocking it: the user adds `"sandbox": { "excludedCommands": ["~/.config/claude/helpers/claude-key.sh *"] }` to `dotfiles/claude/settings.json` (Claude cannot edit that file) and retries.
- [ ] **Step 5: `/exit`, `claude -c`** — `/status` (or the statusline) shows the switched account.
- [ ] **Step 6: Print commit command for the user**
```bash
git -C ~/Viscous/claude-skills add plugins/viscous-skills/commands/key.md
git -C ~/Viscous/claude-skills commit -m "commands: /key switches Claude OAuth account"
```
