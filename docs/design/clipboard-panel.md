# Clipboard panel — design

**Date:** 2026-11-28
**Status:** Implemented on branch `clipboard`; live check pending
**Replaces:** `caelestia clipboard` (`fuzzel --dmenu`) on `SUPER+V`
**Branch:** `clipboard` (merge to `main` only after it works day to day)

## Goal

A Windows-style clipboard history on `SUPER+V`: a list of cards where images show
a thumbnail, so you can see *which* image you are about to paste. Look is free;
context is the point. Today fuzzel shows image entries as a text line with no
preview.

Non-goals: a per-card "…" menu, editing entries.
Anti-goal: touching the live setup before the branch is merged.

## Approaches

| Option | Trade-off |
|---|---|
| Rofi with icon thumbnails | Smallest change, but list-only; no cards, pin or per-item buttons |
| **Quickshell panel (chosen)** | Full control of the card look and pin/delete; more code, but it follows `wallpaper-picker` |
| Fuzzel plus a preview window | fuzzel cannot draw images; needs a second window |

## Decisions

| Question | Decision |
|---|---|
| Shape | Centered layer-shell overlay, vertical list of cards |
| Cards | Text snippet or wide image thumbnail; pin and delete per card; "Clear all" at the top |
| Pinning | Pinned items sit first, survive "Clear all" and cliphist's size limit; stored with their own copy of the content |
| On select | `wl-copy` the item, close, then paste with `wtype` |
| Paste target | Ctrl+Shift+V for terminals, Ctrl+V otherwise, chosen from the focused window class via `hyprctl` |
| Auto-paste | On by default, switchable off by one variable in the helper script |
| Keys | `Esc` close, arrows or `j`/`k` move, `Enter` select, `p` pin/unpin |
| Search | `s` enters search mode: letters filter the list (every word must match; images match "image", pins "pinned"), `Esc` leaves it, `Enter` selects the match. Only the first ~100 characters of long text are searchable (cliphist's preview) |
| Theming | Same `scheme.json` reading as `wallpaper-picker` |
| History source | cliphist; the `wl-paste --watch cliphist store` lines in `startup_apps.lua` stay |

## Architecture

Standalone Quickshell config launched on demand, no daemon. Matches the existing
convention: QML in `dotfiles/quickshell/clipboard-panel/`, live-symlinked through
one line in `home/dotfiles.nix`; a Nix wrapper in `pkgs/` puts `clipboard-panel`
on `PATH` with `quickshell`, `cliphist`, `wl-clipboard`, `wtype`, `jq` and
`imagemagick` bound in. `SUPER+V` in `dotfiles/hypr/lua/keybinds.lua` runs it.

| File | Responsibility |
|---|---|
| `shell.qml` | Overlay window, keyboard focus, key handling, list view |
| `Card.qml` | One entry: snippet or thumbnail, pin and delete buttons |
| `Theme.qml` | Colours from caelestia's `scheme.json` |
| `Store.qml` | Loads entries (cliphist plus pins), exposes pin/delete/clear |
| helper script | Thumbnail cache, pin file, copy and paste; binaries overridable by env var so tests can stub them |
| `tests/` | Shell tests for the helper and package, QML tests, as in `wallpaper-picker` |

Thumbnails are decoded once into a cache under `~/.cache` and reused. Pins live
in a small file under `~/.local/share`.

## Left to the builder

Thumbnail size and cache eviction, card dimensions, exact pin file format,
whether `Store.qml` shells out per action or keeps a long-running process.
Verify by building both hosts: `nixos-rebuild build --flake .#laptop` and `.#nix`.
