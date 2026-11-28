#!/usr/bin/env bash
# Data layer for the clipboard panel: cliphist history plus pins as JSON, and the actions on them.
# Binaries come from env vars so tests can stub them.
set -uo pipefail

# Pins and thumbnails can hold secrets: owner-only.
umask 077

CLIPHIST="${CP_CLIPHIST:-cliphist}"
MAGICK="${CP_MAGICK:-magick}"
WLCOPY="${CP_WLCOPY:-wl-copy}"
WTYPE="${CP_WTYPE:-wtype}"
CACHE="${CP_CACHE_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/clipboard-panel}"
DATA="${CP_DATA_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/clipboard-panel}"
PINS="$DATA/pins"

THUMB_GEOMETRY="480x180>"
MAX_ITEMS=200
SNIPPET_CHARS=200
TERMINALS="${CP_TERMINALS:-^(kitty|Alacritty|foot|footclient|org\.wezfurlong\.wezterm|com\.mitchellh\.ghostty)\$}"
IMAGE_RE='^\[\[ binary data [^]]* (png|jpe?g|bmp|webp|gif)'

# make_thumb <cache key> <command that prints the image bytes...>; prints the PNG path, fails if undecodable.
make_thumb() {
  local key="$1" out; shift
  out="$CACHE/$key.png"
  if [ -s "$out" ]; then echo "$out"; return 0; fi
  mkdir -p "$CACHE"
  if "$@" 2>/dev/null | "$MAGICK" - -thumbnail "$THUMB_GEOMETRY" "png:$out" 2>/dev/null && [ -s "$out" ]; then
    echo "$out"
  else
    rm -f "$out"; return 1
  fi
}

# One TSV row per entry: id, kind, pinned, text, thumb.
history_rows() {
  local id preview kind thumb
  "$CLIPHIST" list 2>/dev/null | head -n "$MAX_ITEMS" | while IFS=$'\t' read -r id preview; do
    preview="${preview//$'\t'/ }"
    kind=text; thumb=""
    if [[ $preview =~ $IMAGE_RE ]] && thumb="$(make_thumb "$id" "$CLIPHIST" decode "$id")"; then
      kind=image
    else
      thumb=""
    fi
    printf '%s\t%s\tfalse\t%s\t%s\n' "$id" "$kind" "$preview" "$thumb"
  done
}

# A pin is one file, <name>.text or <name>.image (the kind is the extension, so a pin lands atomically); ids are p:<name>.
PIN_NAME_RE='^[0-9]+-[0-9a-f]+$'

pin_file() { # <name>: print the pin's path, fail if there is none
  local f
  [[ $1 =~ $PIN_NAME_RE ]] || return 1
  for f in "$PINS/$1.text" "$PINS/$1.image"; do
    [ -f "$f" ] && { echo "$f"; return 0; }
  done
  return 1
}

pin_rows() {
  local file name kind text thumb
  for file in $(ls "$PINS" 2>/dev/null | grep -E '^[0-9]+-[0-9a-f]+\.(text|image)$' | sort -r); do
    name="${file%.*}"; kind="${file##*.}"; file="$PINS/$file"
    thumb=""
    if [ "$kind" = image ]; then
      text="Image"
      thumb="$(make_thumb "p-$name" cat "$file")" || { kind=text; thumb=""; }
    else
      read -r text <<<"$(head -c $((SNIPPET_CHARS * 4)) "$file" | tr -s '[:space:]' ' ' | cut -c1-"$SNIPPET_CHARS")"
    fi
    printf 'p:%s\t%s\ttrue\t%s\t%s\n' "$name" "$kind" "$text" "$thumb"
  done
}

# Drop cached thumbnails that no listed entry uses.
prune_cache() { # <rows>
  local f keep
  keep="$(printf '%s\n' "$1" | cut -f5)"
  for f in "$CACHE"/*.png; do
    [ -e "$f" ] || continue
    grep -qxF "$f" <<<"$keep" || rm -f "$f"
  done
}

cmd_list() {
  local rows
  rows="$(pin_rows; history_rows)"
  prune_cache "$rows"
  printf '%s\n' "$rows" | jq -Rn '[inputs | select(length > 0) | split("\t")
    | {id: .[0], kind: .[1], pinned: (.[2] == "true"), text: .[3], thumb: (.[4] // "")}]'
}

history_line() { "$CLIPHIST" list | awk -F'\t' -v id="$1" '$1 == id { print; exit }'; }

cmd_delete() {
  local line file
  if [[ $1 == p:* ]]; then
    file="$(pin_file "${1#p:}")" || return 1
    rm -f "$file" "$CACHE/p-${1#p:}.png"
    return 0
  fi
  line="$(history_line "$1")"
  [ -n "$line" ] || return 1
  printf '%s\n' "$line" | "$CLIPHIST" delete
}

# Moves an entry out of cliphist so "Clear all" and its size limit can't drop it.
cmd_pin() {
  local line name kind tmp
  line="$(history_line "$1")"
  [ -n "$line" ] || return 1
  kind=text
  [[ ${line#*$'\t'} =~ $IMAGE_RE ]] && kind=image
  mkdir -p "$PINS"; chmod 700 "$DATA" "$PINS"
  tmp="$(mktemp "$PINS/.new.XXXXXX")"
  if ! "$CLIPHIST" decode "$1" > "$tmp" || [ ! -s "$tmp" ]; then rm -f "$tmp"; return 1; fi
  name="$(date +%s%N)-$(sha256sum "$tmp" | cut -c1-8)"
  mv "$tmp" "$PINS/$name.$kind"
  cmd_delete "$1"
}

cmd_unpin() {
  local file
  file="$(pin_file "${1#p:}")" || return 1
  "$CLIPHIST" store < "$file" || return 1
  rm -f "$file" "$CACHE/p-${1#p:}.png"
}

# Copies the entry, then pastes into the window that had focus before the panel (CP_WINDOW_CLASS).
cmd_select() {
  local id="$1" tmp
  tmp="$(mktemp)"; trap 'rm -f "$tmp"' RETURN
  if [[ $id == p:* ]]; then
    cat "$(pin_file "${id#p:}")" > "$tmp" 2>/dev/null
  else
    "$CLIPHIST" decode "$id" > "$tmp" 2>/dev/null
  fi
  [ -s "$tmp" ] || return 1
  "$WLCOPY" < "$tmp" || return 1
  [ "${CP_PASTE:-1}" = 0 ] && return 0
  sleep "${CP_PASTE_DELAY:-0.15}"
  if [[ ${CP_WINDOW_CLASS-} =~ $TERMINALS ]]; then
    "$WTYPE" -M ctrl -M shift -k v -m shift -m ctrl
  else
    "$WTYPE" -M ctrl -k v -m ctrl
  fi
}

cmd_clear() { "$CLIPHIST" wipe; }

case "${1-}" in
  list)   cmd_list ;;
  delete) cmd_delete "${2:?id}" ;;
  pin)    cmd_pin "${2:?id}" ;;
  unpin)  cmd_unpin "${2:?id}" ;;
  select) cmd_select "${2:?id}" ;;
  clear)  cmd_clear ;;
  *)      echo "usage: clipboard.sh list|select ID|pin ID|unpin ID|delete ID|clear" >&2; exit 2 ;;
esac
