# Clipboard Panel Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `SUPER+V` opens a Quickshell panel of clipboard-history cards with image thumbnails, pinning, delete, clear-all, and copy-then-paste on select.

**Architecture:** A bash helper (`clipboard.sh`) owns all data work (cliphist, thumbnails, pins, copy, paste) and prints JSON; thin QML (`Store`, `Card`, `shell.qml`, `Theme`) renders it. Packaged and wired exactly like `wallpaper-picker`: QML live-symlinked from `dotfiles/quickshell/`, wrapper in `pkgs/`.

**Tech Stack:** Quickshell/QML, bash, cliphist, wl-clipboard, wtype, imagemagick, jq, Nix (`writeShellApplication`).

**Spec:** `docs/design/clipboard-panel.md`

## Global Constraints

- Work on branch `clipboard`; never create or switch branches. The live config must not change on `main`/`VM`.
- Repo rule: one short *why* comment per feature, no history or paragraphs. Scripts in `dotfiles/hypr/scripts/` are PascalCase (not relevant here: helper lives beside the QML as `clipboard.sh`, like `apply.sh`).
- Mirror `dotfiles/quickshell/wallpaper-picker/` (layout, `Theme.qml` reading `~/.local/state/caelestia/scheme.json`, `tests/run-qml-tests.sh`, `tests/package_test.sh`).
- Helper binaries overridable by env var so tests can stub them: `CP_CLIPHIST`, `CP_WLCOPY`, `CP_WTYPE`, `CP_MAGICK`. State dirs: `CP_CACHE_DIR` (default `${XDG_CACHE_HOME:-$HOME/.cache}/clipboard-panel`), `CP_DATA_DIR` (default `${XDG_DATA_HOME:-$HOME/.local/share}/clipboard-panel`).
- Auto-paste on by default, off with `CP_PASTE=0`. Terminal classes (Ctrl+Shift+V) default regex `^(kitty|Alacritty|foot|footclient|org\.wezfurlong\.wezterm|com\.mitchellh\.ghostty)$`, override `CP_TERMINALS`; focused class arrives in `CP_WINDOW_CLASS` (captured by the wrapper at launch, as `WP_OUTPUT` is).
- Pins hold clipboard secrets in plaintext: `$CP_DATA_DIR` mode 700, files mode 600.
- Git: the agent never runs git write commands. Every "commit" step prints a command for the user to run, with no Claude attribution, on branch `clipboard`, no push. New files must be `git add`-ed before `nixos-rebuild build --flake .#…` (flakes ignore untracked files); the package test uses `path:` and doesn't need it.

## Review Focus

- Empty history: panel shows "Nothing copied yet", no error, `Enter` is a no-op.
- Multi-line, tabbed or very long text: card shows one line, truncated.
- Corrupt image or non-image binary entry: card falls back to a text card, list still renders.
- "Clear all" with pins present: pins survive; with only pins, they stay.
- Unknown or empty `CP_WINDOW_CLASS`: pastes with plain Ctrl+V; `CP_PASTE=0` copies only.

## File Structure

| File | Responsibility |
|---|---|
| `dotfiles/quickshell/clipboard-panel/clipboard.sh` | `list`, `pin`, `unpin`, `delete`, `clear`, `select` subcommands |
| `…/Theme.qml` | Colours from caelestia `scheme.json` (copy of wallpaper-picker's pattern, same property names) |
| `…/Store.qml` | Runs the helper; exposes `entries` and actions |
| `…/Card.qml` | One entry card |
| `…/shell.qml` | Overlay window, list, keys |
| `…/tests/` | `helper_test.sh`, `theme_test.qml`, `store_test.qml`, `run-qml-tests.sh`, `package_test.sh`, `shell_test.sh` |
| `pkgs/clipboard-panel.nix` | Wrapper binary `clipboard-panel` |
| `overlays/default.nix`, `home/desktop/session-tools.nix`, `home/dotfiles.nix`, `dotfiles/hypr/lua/keybinds.lua` | Wiring |

---

### Task 1: Helper — list, thumbnails, delete, clear

**Files:**
- Create: `dotfiles/quickshell/clipboard-panel/clipboard.sh` (executable)
- Test: `dotfiles/quickshell/clipboard-panel/tests/helper_test.sh`

**Interfaces:**
- Produces: `clipboard.sh list` → stdout JSON array, pins first, then history newest first, max 200 history items. Element: `{"id": string, "kind": "text"|"image", "pinned": bool, "text": string, "thumb": string}`. History `id` is the cliphist numeric id as a string; `thumb` is an absolute PNG path or `""`.
- Produces: `clipboard.sh delete <id>`, `clipboard.sh clear` (wipes cliphist history only).

- [ ] **Step 1: Write `helper_test.sh`** using the `check` helper from `tests/package_test.sh` and a temp dir with a stub `cliphist` (`CP_CLIPHIST`) whose `list` prints tab-separated lines (`3\t[[ binary data 12 KiB png 800x600 ]]`, `2\tline one  two`, `1\t[[ binary data 3 KiB png 1x1 ]]`), `decode 3` printing a real tiny PNG, `decode 1` printing garbage, and `delete`/`wipe` logging to a file; a stub `CP_MAGICK` that copies stdin to the target path (fails when stdin is garbage). Tests:
  - `list` on the fixture: 3 elements in order `3,2,1`; `.[0].kind=="image"`, `.[0].thumb` exists as a file under `$CP_CACHE_DIR`; `.[1]` is `{"kind":"text","text":"line one  two","thumb":""}`.
  - corrupt image (id 1): `kind=="text"`, `thumb==""`, `text` non-empty, exit 0 (Review Focus: corrupt image).
  - empty `cliphist list` output → `[]`.
  - a second `list` doesn't re-run the magick stub for id 3 (stub logs calls; count stays 1).
  - a cache PNG for an id no longer listed is removed.
  - `delete 2` calls stub `delete` with the line for id 2 on stdin; `clear` calls stub `wipe`.
  - Ends `ALL PASS` / `FAILURES=n` like the other test scripts.

- [ ] **Step 2: Run** `bash dotfiles/quickshell/clipboard-panel/tests/helper_test.sh` — Expected: FAIL (script missing).

- [ ] **Step 3: Implement `clipboard.sh`** with `set -uo pipefail`, env-var binaries per Global Constraints, a `case "$1"` dispatcher. History parsing: image if the preview matches `\[\[ binary data [^]]* (png|jpe?g|bmp|webp|gif)`; thumbnail = `cliphist decode ID | magick - -thumbnail 480x180 png:$CACHE/ID.png`, generated only if missing, file removed and entry downgraded to text with preview as `text` on failure. Build JSON with `jq -n`/`jq -s`, never string concatenation. `delete` pipes the matching `cliphist list` line to `cliphist delete`.

- [ ] **Step 4: Run the test** — Expected: `ALL PASS`.

- [ ] **Step 5: Print this commit command for the user (do not run):**
`git add dotfiles/quickshell/clipboard-panel && git commit -s -m "clipboard-panel: helper lists history with image thumbnails"`

---

### Task 2: Helper — pinning

**Files:**
- Modify: `dotfiles/quickshell/clipboard-panel/clipboard.sh`
- Modify: `dotfiles/quickshell/clipboard-panel/tests/helper_test.sh`

**Interfaces:**
- Consumes: Task 1 `list`, `delete`, `clear`.
- Produces: `clipboard.sh pin <history-id>` (saves content under `$CP_DATA_DIR/pins/`, deletes the history entry), `clipboard.sh unpin <pin-id>` (restores content to history via `cliphist store`, removes the pin). Pin ids are `p:<name>`; `list` includes them first with `"pinned": true`, with thumbnails cached the same way as history images.

- [ ] **Step 1: Add tests** (stub `cliphist store` logs stdin length to a file; `decode` as in Task 1):
  - `pin 2` → `list` first element has `pinned==true`, `id` starting `p:`, `text=="line one  two"`; stub `delete` was called for id 2; `$CP_DATA_DIR` is mode 700 and pin files mode 600.
  - `pin 3` (image) → pinned element has `kind=="image"` and a thumbnail file.
  - multi-line, tabbed, 5000-char text pinned → `.text` has no `\n`/`\t` and length ≤ 200 (Review Focus: long text).
  - `clear` with pins present → pins still listed; `clear` then `list` with only pins → still listed.
  - `unpin p:<name>` → pin gone from `list`, stub `store` received the original bytes.

- [ ] **Step 2: Run** — Expected: new tests FAIL, Task 1 tests still pass.

- [ ] **Step 3: Implement** `pin`/`unpin` and extend `list`. Pin storage format is the builder's call; it must keep raw bytes plus whether it is text or image, and sort newest pin first. Text snippets for pins: strip control whitespace to single spaces, cap at 200 chars.

- [ ] **Step 4: Run** — Expected: `ALL PASS`.

- [ ] **Step 5: Print commit command:** `git add dotfiles/quickshell/clipboard-panel && git commit -s -m "clipboard-panel: pin items outside cliphist history"`

---

### Task 3: Helper — select and paste

**Files:**
- Modify: `dotfiles/quickshell/clipboard-panel/clipboard.sh`
- Modify: `dotfiles/quickshell/clipboard-panel/tests/helper_test.sh`

**Interfaces:**
- Consumes: Task 2 pin storage.
- Produces: `clipboard.sh select <id>` for history and `p:` ids: copies via `wl-copy` (content on stdin, no `--type`), waits `CP_PASTE_DELAY` (default `0.15` s) for focus to return, then sends keys with `wtype` unless `CP_PASTE=0`. Terminal class → `-M ctrl -M shift -k v -m shift -m ctrl`; anything else, including empty class → `-M ctrl -k v -m ctrl`.

- [ ] **Step 1: Add tests** with stub `CP_WLCOPY` (writes stdin to a file) and `CP_WTYPE` (logs argv), `CP_PASTE_DELAY=0`:
  - `select 2` → copied bytes equal `decode 2` output; wtype args are the Ctrl+V form with `CP_WINDOW_CLASS=firefox`.
  - `CP_WINDOW_CLASS=kitty` → Ctrl+Shift+V form; `foot` too; `CP_WINDOW_CLASS=` (empty) → Ctrl+V.
  - `CP_PASTE=0` → copied, wtype log empty.
  - `select p:<name>` (from a pin) copies the pinned bytes.
  - `select 9999` (unknown id) exits non-zero and doesn't call wtype.

- [ ] **Step 2: Run** — Expected: new tests FAIL.

- [ ] **Step 3: Implement** `select`. Fail before copying if the id can't be decoded.

- [ ] **Step 4: Run** — Expected: `ALL PASS`.

- [ ] **Step 5: Print commit command:** `git add dotfiles/quickshell/clipboard-panel && git commit -s -m "clipboard-panel: select copies then pastes into the focused window"`

---

### Task 4: Theme and Store

**Files:**
- Create: `dotfiles/quickshell/clipboard-panel/Theme.qml`, `Store.qml`
- Create: `dotfiles/quickshell/clipboard-panel/theme_test.qml`, `store_test.qml`
- Create: `dotfiles/quickshell/clipboard-panel/tests/run-qml-tests.sh`

**Interfaces:**
- Produces `Theme` (Item, same properties as `wallpaper-picker/Theme.qml`: `background, surface, surfaceHigh, onSurface, outline, primary, loaded`, plus `schemePath`).
- Produces `Store` (Item): `property var entries` (array in `list` JSON shape), `property bool loading`, `property string script` (default: `clipboard.sh` beside the QML, overridable by env `CP_SCRIPT`), functions `reload()`, `pin(id)`, `unpin(id)`, `remove(id)`, `clearAll()`, `select(id)`. Mutating actions run the helper then `reload()`. `select(id)` uses `Quickshell.execDetached` so it outlives the panel.

- [ ] **Step 1: Write `theme_test.qml`** by following `wallpaper-picker/theme_test.qml` (good scheme, missing `colours` key, partial scheme → fallback values) — same fixtures and `WP_TEST_*`-style env vars, renamed `CP_TEST_*`.
- [ ] **Step 2: Write `store_test.qml`** against `CP_TEST_STUB`, a shell stub whose `list` prints a fixed 2-entry JSON and which logs each other argv line to `CP_TEST_LOG`. Assertions: after `reload()` `entries.length === 2` and `entries[0].id` matches; `pin("2")` logs `pin 2` then reloads (stub list call count 2); `remove`, `unpin`, `clearAll` log `delete 2`, `unpin p:x`, `clear`; an empty-array stub gives `entries.length === 0` and `loading === false`; stub printing invalid JSON leaves `entries` as `[]` without throwing. Prints `ALL PASS`.
- [ ] **Step 3: Write `run-qml-tests.sh`** modelled on `wallpaper-picker/tests/run-qml-tests.sh` (stub helper, fixtures, `run_test`, `ALL SUITES PASS`).
- [ ] **Step 4: Run** `bash dotfiles/quickshell/clipboard-panel/tests/run-qml-tests.sh` — Expected: FAIL (components missing).
- [ ] **Step 5: Implement `Theme.qml` and `Store.qml`.** Store uses `Process` with `StdioCollector`; parse errors yield `[]`.
- [ ] **Step 6: Run** — Expected: `ALL SUITES PASS`.
- [ ] **Step 7: Print commit command:** `git add dotfiles/quickshell/clipboard-panel && git commit -s -m "clipboard-panel: theme and store QML"`

---

### Task 5: Card and shell

**Files:**
- Create: `dotfiles/quickshell/clipboard-panel/Card.qml`, `shell.qml`
- Create: `dotfiles/quickshell/clipboard-panel/tests/shell_test.sh`

**Interfaces:**
- Consumes: `Store`, `Theme` from Task 4.
- Produces `Card` (Item): `property var entry`, `property bool selected`; signals `activated()`, `pinToggled()`, `removed()`. Image entries render `entry.thumb` as a wide thumbnail; text entries render `entry.text` (max 2 lines, elided). Pin and delete icons at the right; a pinned card shows a filled pin.
- Produces `shell.qml`: `ShellRoot` with one overlay `PanelWindow` (layer Overlay, namespace `clipboard-panel`, exclusive keyboard focus, `exclusionMode: Ignore`), dimmed backdrop whose click closes, centered ~440×600 panel with header "Clipboard" and a "Clear all" button, `ListView` over `store.entries`. Empty list shows "Nothing copied yet". Keys: `Esc` quit; `Up`/`k`, `Down`/`j` move; `Enter` → `store.select(current.id)` then `Qt.quit()`; `p` toggles pin; `Delete`/`x` removes the current item. `currentIndex` clamps after reload, including to 0 on an empty list. Header comment: `// See docs/design/clipboard-panel.md`.

- [ ] **Step 1: Write `shell_test.sh`** as a manual end-to-end like `wallpaper-picker/tests/shell_test.sh` (SKIP without `wtype` or `WAYLAND_DISPLAY`): fake `$HOME` with a stub `clipboard.sh` whose `list` returns 2 entries and which logs argv; start `quickshell -p` on the dir; with `wtype` send `j`, `p`, `Return`; assert the log contains `pin <id of second>` and `select <id of second>` and the process exited. A second case sends only `Escape` and asserts it exits with no `select` in the log.
- [ ] **Step 2: Implement `Card.qml` and `shell.qml`.**
- [ ] **Step 3: Verify by hand** (live Wayland session): `QT_QPA_PLATFORM=wayland quickshell -p dotfiles/quickshell/clipboard-panel` — Expected: panel opens centered showing the current clipboard history with thumbnails for image entries; `Esc` closes it. Then run `bash dotfiles/quickshell/clipboard-panel/tests/run-qml-tests.sh` (still passes) and `bash dotfiles/quickshell/clipboard-panel/tests/shell_test.sh`.
- [ ] **Step 4: Print commit command:** `git add dotfiles/quickshell/clipboard-panel && git commit -s -m "clipboard-panel: card list overlay with pin, delete and keyboard control"`

---

### Task 6: Package and wiring

**Files:**
- Create: `pkgs/clipboard-panel.nix`, `dotfiles/quickshell/clipboard-panel/tests/package_test.sh`
- Modify: `overlays/default.nix` (add `clipboard-panel = final.callPackage ../pkgs/clipboard-panel.nix { };` beside `wallpaper-picker`, line 28-29)
- Modify: `home/desktop/session-tools.nix` (add `clipboard-panel   # SUPER+V (docs/design/clipboard-panel.md)` to `home.packages`)
- Modify: `home/dotfiles.nix` (add `"quickshell/clipboard-panel" = "quickshell/clipboard-panel";` after the rope-select line)
- Modify: `dotfiles/hypr/lua/keybinds.lua:35-37` (`SUPER+V` runs `clipboard-panel`; fix the comment to say "via clipboard-panel")

**Interfaces:**
- Produces: binary `clipboard-panel` on `PATH`. The wrapper bakes `quickshell cliphist wl-clipboard wtype imagemagick jq coreutils` into its PATH, checks `$CONFIG_DIR` (`${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/clipboard-panel`) exists, exports `CP_WINDOW_CLASS` from `hyprctl -j activewindow | jq -r .class` captured **before** launching, then `exec quickshell -p "$CONFIG_DIR"`. As in `pkgs/wallpaper-picker.nix`, `hyprctl` is not a runtime input.

- [ ] **Step 1: Write `package_test.sh`** like `wallpaper-picker/tests/package_test.sh` for `clipboard-panel`: builds, binary executable, wrapper text mentions `quickshell`, `wtype` and `CP_WINDOW_CLASS`.
- [ ] **Step 2: Run** `bash dotfiles/quickshell/clipboard-panel/tests/package_test.sh` — Expected: FAIL (package missing).
- [ ] **Step 3: Implement the package and the four wiring edits.** Keep `pkgs.fuzzel` in `home/desktop/caelestia.nix` (caelestia's own `clipboard` command still needs it).
- [ ] **Step 4: Run** the package test — Expected: `ALL PASS`.
- [ ] **Step 5: Print for the user** (new files must be tracked before flake builds):
`git add pkgs/clipboard-panel.nix dotfiles/quickshell/clipboard-panel`, then build both hosts: `nixos-rebuild build --flake .#laptop` and `nixos-rebuild build --flake .#nix` — Expected: both succeed. Agent also runs the builds once the user has added the files.
- [ ] **Step 6: Print commit command:** `git add -A pkgs overlays home dotfiles && git commit -s -m "clipboard-panel: package it and bind SUPER+V"` — note it touches `dotfiles/hypr/lua`, but nothing deploys from `clipboard` (deploy is `main`-only).

---

### Task 7: Live check and doc status

**Files:**
- Modify: `docs/design/clipboard-panel.md` (set `Status:` to `Implemented`)

- [ ] **Step 1:** User runs `rebuild` on the `clipboard` branch. Verify by hand: copy text, copy a screenshot, press `SUPER+V` → both appear with the screenshot as a thumbnail; `Enter` on the image pastes it into a browser, on text pastes into kitty (Ctrl+Shift+V path); `p` pins and the pin survives "Clear all".
- [ ] **Step 2:** Update the doc status; print the commit command: `git add docs/design/clipboard-panel.md && git commit -s -m "docs: mark clipboard panel implemented"`.
- [ ] **Step 3:** User merges when satisfied (their command, not the agent's).
